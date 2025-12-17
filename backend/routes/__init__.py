"""
Routes Package

Centralizes all API route definitions.
"""

from .profile_routes import router as profile_router

__all__ = ['profile_router']