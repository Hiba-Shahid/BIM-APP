"""
Utilities package initialization.
Provides access to all utility functions and classes.
"""
from .exceptions import (
    BIMError,
    ValidationError,
    NotFoundError,
    DatabaseError,
    AuthenticationError,
    AuthorizationError,
    ExternalServiceError,
    FileUploadError,
    ConfigurationError,
    RateLimitError
)

from .validators import (
    Validator,
    validate_model_data,
    validate_pagination_params
)

from .helpers import (
    generate_unique_id,
    generate_secure_token,
    generate_hash,
    verify_hash,
    get_utc_now,
    format_datetime,
    parse_datetime,
    round_decimal,
    calculate_bmi,
    get_bmi_category,
    calculate_bmr,
    calculate_tdee,
    calculate_calorie_target,
    calculate_macros,
    calculate_water_target,
    convert_units,
    paginate_list,
    sanitize_filename,
    generate_slug
)

from .storage import (
    StorageManager,
    # storage_manager,  # Disabled - causes Firebase init issues
    validate_image_file,
    get_image_storage_path,
    guess_content_type
)

__all__ = [
    # Exceptions
    'BIMError',
    'ValidationError',
    'NotFoundError',
    'DatabaseError',
    'AuthenticationError',
    'AuthorizationError',
    'ExternalServiceError',
    'FileUploadError',
    'ConfigurationError',
    'RateLimitError',
    
    # Validators
    'Validator',
    'validate_model_data',
    'validate_pagination_params',
    
    # Helpers
    'generate_unique_id',
    'generate_secure_token',
    'generate_hash',
    'verify_hash',
    'get_utc_now',
    'format_datetime',
    'parse_datetime',
    'round_decimal',
    'calculate_bmi',
    'get_bmi_category',
    'calculate_bmr',
    'calculate_tdee',
    'calculate_calorie_target',
    'calculate_macros',
    'calculate_water_target',
    'convert_units',
    'paginate_list',
    'sanitize_filename',
    'generate_slug',
    
    # Storage
    'StorageManager',
    'storage_manager',
    'validate_image_file',
    'get_image_storage_path',
    'guess_content_type'
]