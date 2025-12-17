"""
Background Tasks

Handles periodic cleanup and maintenance tasks for the authentication system.
"""

import asyncio
from datetime import datetime, timedelta
from structlog import get_logger

from services.token_service import token_service
from services.rate_limit_service import rate_limit_service

logger = get_logger(__name__)


class BackgroundTaskManager:
    """Manages background tasks for maintenance and cleanup."""
    
    def __init__(self):
        self.tasks = {}
        self.running = False
    
    async def start(self):
        """Start all background tasks."""
        if self.running:
            return
        
        self.running = True
        logger.info("Starting background tasks")
        
        # Start cleanup tasks
        self.tasks["token_cleanup"] = asyncio.create_task(self._token_cleanup_loop())
        self.tasks["rate_limit_cleanup"] = asyncio.create_task(self._rate_limit_cleanup_loop())
        
        logger.info("Background tasks started successfully")
    
    async def stop(self):
        """Stop all background tasks."""
        if not self.running:
            return
        
        self.running = False
        logger.info("Stopping background tasks")
        
        # Cancel all tasks
        for task_name, task in self.tasks.items():
            if not task.done():
                task.cancel()
                try:
                    await task
                except asyncio.CancelledError:
                    logger.info(f"Task {task_name} cancelled")
        
        self.tasks.clear()
        logger.info("Background tasks stopped")
    
    async def _token_cleanup_loop(self):
        """Periodic cleanup of expired tokens."""
        while self.running:
            try:
                # Clean up every hour
                await asyncio.sleep(3600)
                
                if not self.running:
                    break
                
                logger.info("Running token cleanup")
                
                # Clean up expired blacklisted tokens
                cleaned_count = await token_service.cleanup_expired_tokens()
                
                logger.info(f"Token cleanup completed, removed {cleaned_count} expired tokens")
                
            except asyncio.CancelledError:
                break
            except Exception as e:
                logger.error(f"Error in token cleanup: {str(e)}")
                # Wait before retrying
                await asyncio.sleep(300)  # 5 minutes
    
    async def _rate_limit_cleanup_loop(self):
        """Periodic cleanup of expired rate limits."""
        while self.running:
            try:
                # Clean up every 30 minutes
                await asyncio.sleep(1800)
                
                if not self.running:
                    break
                
                logger.info("Running rate limit cleanup")
                
                # Clean up expired rate limit entries
                cleaned_count = await rate_limit_service.cleanup_expired_limits()
                
                logger.info(f"Rate limit cleanup completed, removed {cleaned_count} expired entries")
                
            except asyncio.CancelledError:
                break
            except Exception as e:
                logger.error(f"Error in rate limit cleanup: {str(e)}")
                # Wait before retrying
                await asyncio.sleep(300)  # 5 minutes


# Global instance
background_task_manager = BackgroundTaskManager()