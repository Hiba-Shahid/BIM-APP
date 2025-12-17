"""
Custom exceptions for the BIM nutrition app backend.
"""


class BIMError(Exception):
    """Base exception for BIM application errors."""
    
    def __init__(self, message: str, code: str = None, details: dict = None):
        self.message = message
        self.code = code or self.__class__.__name__
        self.details = details or {}
        super().__init__(self.message)


class ValidationError(BIMError):
    """Exception raised for data validation errors."""
    pass


class NotFoundError(BIMError):
    """Exception raised when a resource is not found."""
    pass


class ConflictError(BIMError):
    """Exception raised when a resource conflict occurs."""
    pass


class DatabaseError(BIMError):
    """Exception raised for database operation errors."""
    pass


class AuthenticationError(BIMError):
    """Exception raised for authentication errors."""
    pass


class AuthorizationError(BIMError):
    """Exception raised for authorization/permission errors."""
    pass


class ExternalServiceError(BIMError):
    """Exception raised for external service errors (weather API, etc.)."""
    pass


class WeatherServiceError(BIMError):
    """Exception raised when weather service operations fail."""
    pass


class ExternalAPIError(BIMError):
    """Exception raised when external API calls fail."""
    pass


class FileUploadError(BIMError):
    """Exception raised for file upload errors."""
    pass


class ConfigurationError(BIMError):
    """Exception raised for configuration errors."""
    pass


class RateLimitError(BIMError):
    """Exception raised when rate limits are exceeded."""
    pass