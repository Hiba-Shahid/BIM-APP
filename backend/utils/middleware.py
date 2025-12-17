"""
Request Logging Middleware

Provides structured logging for API requests and responses.
"""

import time
import uuid
from typing import Callable
from fastapi import Request, Response
from fastapi.responses import JSONResponse
from structlog import get_logger

logger = get_logger(__name__)


async def logging_middleware(request: Request, call_next: Callable) -> Response:
    """
    Middleware to log all requests and responses with timing and correlation IDs.
    
    Args:
        request: FastAPI request object
        call_next: Next middleware/endpoint in chain
        
    Returns:
        Response from downstream handlers
    """
    # Generate correlation ID for request tracking
    correlation_id = str(uuid.uuid4())
    
    # Add correlation ID to request state for access in endpoints
    request.state.correlation_id = correlation_id
    
    start_time = time.time()
    
    # Extract request information
    method = request.method
    url = str(request.url)
    client_ip = request.client.host if request.client else "unknown"
    user_agent = request.headers.get("user-agent", "")
    
    # Log incoming request
    logger.info(
        "Incoming request",
        correlation_id=correlation_id,
        method=method,
        url=url,
        client_ip=client_ip,
        user_agent=user_agent
    )
    
    try:
        # Process request
        response = await call_next(request)
        
        # Calculate processing time
        process_time = time.time() - start_time
        
        # Log successful response
        logger.info(
            "Request completed",
            correlation_id=correlation_id,
            method=method,
            url=url,
            status_code=response.status_code,
            process_time_ms=round(process_time * 1000, 2)
        )
        
        # Add correlation ID to response headers
        response.headers["X-Correlation-ID"] = correlation_id
        
        return response
        
    except Exception as e:
        # Calculate processing time for failed requests
        process_time = time.time() - start_time
        
        # Log error
        logger.error(
            "Request failed",
            correlation_id=correlation_id,
            method=method,
            url=url,
            error=str(e),
            error_type=type(e).__name__,
            process_time_ms=round(process_time * 1000, 2)
        )
        
        # Re-raise exception to be handled by error handlers
        raise


async def error_logging_middleware(request: Request, call_next: Callable) -> Response:
    """
    Middleware to catch and log unhandled exceptions.
    
    Args:
        request: FastAPI request object
        call_next: Next middleware/endpoint in chain
        
    Returns:
        Response or error response for unhandled exceptions
    """
    try:
        return await call_next(request)
    except Exception as e:
        correlation_id = getattr(request.state, 'correlation_id', 'unknown')
        
        logger.error(
            "Unhandled exception in request",
            correlation_id=correlation_id,
            method=request.method,
            url=str(request.url),
            error=str(e),
            error_type=type(e).__name__
        )
        
        # Return generic error response
        return JSONResponse(
            status_code=500,
            content={
                "status": "error",
                "message": "Internal server error",
                "error": {
                    "type": "InternalServerError",
                    "correlation_id": correlation_id
                }
            },
            headers={"X-Correlation-ID": correlation_id}
        )