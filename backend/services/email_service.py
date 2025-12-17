"""
Email Service

Handles email delivery for authentication processes including verification,
password reset, welcome emails, and notifications using configurable providers.
"""

import smtplib
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from datetime import datetime, timedelta
from typing import Optional, Dict, Any, List
import asyncio
import httpx
from structlog import get_logger

from config import get_settings
from models.auth_models import EmailType
from utils.exceptions import ExternalAPIError, ValidationError
from services.base_service import BaseService

logger = get_logger(__name__)
settings = get_settings()


class EmailTemplate:
    """Email template management."""
    
    @staticmethod
    def get_verification_email(
        user_name: str, 
        verification_link: str,
        frontend_url: str
    ) -> Dict[str, str]:
        """Generate email verification template."""
        subject = "Verify Your BIM App Account"
        
        html_body = f"""
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <title>Verify Your Account</title>
            <style>
                body {{ font-family: Arial, sans-serif; line-height: 1.6; margin: 0; padding: 0; }}
                .container {{ max-width: 600px; margin: 0 auto; padding: 20px; }}
                .header {{ background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); color: white; padding: 30px; text-align: center; }}
                .content {{ background: #f9f9f9; padding: 30px; }}
                .button {{ display: inline-block; background: #667eea; color: white; padding: 12px 30px; text-decoration: none; border-radius: 5px; }}
                .footer {{ background: #333; color: white; padding: 20px; text-align: center; font-size: 12px; }}
                .warning {{ background: #fff3cd; border: 1px solid #ffeaa7; padding: 15px; margin: 20px 0; border-radius: 5px; }}
            </style>
        </head>
        <body>
            <div class="container">
                <div class="header">
                    <h1>Welcome to BIM App!</h1>
                    <p>Body Intelligence & Meals</p>
                </div>
                
                <div class="content">
                    <h2>Hello {user_name}!</h2>
                    
                    <p>Thank you for signing up for BIM App. To complete your registration and start tracking your nutrition journey, please verify your email address.</p>
                    
                    <div style="text-align: center; margin: 30px 0;">
                        <a href="{verification_link}" class="button">Verify Email Address</a>
                    </div>
                    
                    <p>If the button doesn't work, you can copy and paste this link into your browser:</p>
                    <p style="word-break: break-all; background: #f0f0f0; padding: 10px;">{verification_link}</p>
                    
                    <div class="warning">
                        <strong>⚠️ Important:</strong> This verification link will expire in 24 hours for security reasons.
                    </div>
                    
                    <p>If you didn't create an account with BIM App, please ignore this email.</p>
                </div>
                
                <div class="footer">
                    <p>&copy; 2025 BIM App. All rights reserved.</p>
                    <p>Need help? Contact us at <a href="mailto:support@bimapp.com" style="color: #667eea;">support@bimapp.com</a></p>
                </div>
            </div>
        </body>
        </html>
        """
        
        text_body = f"""
        Welcome to BIM App!
        
        Hello {user_name}!
        
        Thank you for signing up for BIM App. To complete your registration, please verify your email address by clicking the link below:
        
        {verification_link}
        
        This verification link will expire in 24 hours for security reasons.
        
        If you didn't create an account with BIM App, please ignore this email.
        
        Best regards,
        The BIM App Team
        
        Need help? Contact us at support@bimapp.com
        """
        
        return {"subject": subject, "html": html_body, "text": text_body}
    
    @staticmethod
    def get_password_reset_email(
        user_name: str, 
        reset_link: str,
        frontend_url: str
    ) -> Dict[str, str]:
        """Generate password reset email template."""
        subject = "Reset Your BIM App Password"
        
        html_body = f"""
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <title>Reset Your Password</title>
            <style>
                body {{ font-family: Arial, sans-serif; line-height: 1.6; margin: 0; padding: 0; }}
                .container {{ max-width: 600px; margin: 0 auto; padding: 20px; }}
                .header {{ background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); color: white; padding: 30px; text-align: center; }}
                .content {{ background: #f9f9f9; padding: 30px; }}
                .button {{ display: inline-block; background: #e74c3c; color: white; padding: 12px 30px; text-decoration: none; border-radius: 5px; }}
                .footer {{ background: #333; color: white; padding: 20px; text-align: center; font-size: 12px; }}
                .warning {{ background: #fff3cd; border: 1px solid #ffeaa7; padding: 15px; margin: 20px 0; border-radius: 5px; }}
                .security {{ background: #d4edda; border: 1px solid #c3e6cb; padding: 15px; margin: 20px 0; border-radius: 5px; }}
            </style>
        </head>
        <body>
            <div class="container">
                <div class="header">
                    <h1>Password Reset Request</h1>
                    <p>BIM App Security</p>
                </div>
                
                <div class="content">
                    <h2>Hello {user_name}!</h2>
                    
                    <p>We received a request to reset your password for your BIM App account. If you made this request, click the button below to set a new password:</p>
                    
                    <div style="text-align: center; margin: 30px 0;">
                        <a href="{reset_link}" class="button">Reset Password</a>
                    </div>
                    
                    <p>If the button doesn't work, you can copy and paste this link into your browser:</p>
                    <p style="word-break: break-all; background: #f0f0f0; padding: 10px;">{reset_link}</p>
                    
                    <div class="warning">
                        <strong>⚠️ Important:</strong> This password reset link will expire in 24 hours for security reasons.
                    </div>
                    
                    <div class="security">
                        <strong>🔒 Security Notice:</strong> If you didn't request this password reset, please ignore this email. Your account remains secure.
                    </div>
                </div>
                
                <div class="footer">
                    <p>&copy; 2025 BIM App. All rights reserved.</p>
                    <p>Need help? Contact us at <a href="mailto:support@bimapp.com" style="color: #667eea;">support@bimapp.com</a></p>
                </div>
            </div>
        </body>
        </html>
        """
        
        text_body = f"""
        Password Reset Request - BIM App
        
        Hello {user_name}!
        
        We received a request to reset your password for your BIM App account. If you made this request, click the link below to set a new password:
        
        {reset_link}
        
        This password reset link will expire in 24 hours for security reasons.
        
        If you didn't request this password reset, please ignore this email. Your account remains secure.
        
        Best regards,
        The BIM App Team
        
        Need help? Contact us at support@bimapp.com
        """
        
        return {"subject": subject, "html": html_body, "text": text_body}
    
    @staticmethod
    def get_welcome_email(user_name: str, frontend_url: str) -> Dict[str, str]:
        """Generate welcome email template."""
        subject = "Welcome to BIM App - Let's Start Your Nutrition Journey!"
        
        html_body = f"""
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <title>Welcome to BIM App</title>
            <style>
                body {{ font-family: Arial, sans-serif; line-height: 1.6; margin: 0; padding: 0; }}
                .container {{ max-width: 600px; margin: 0 auto; padding: 20px; }}
                .header {{ background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); color: white; padding: 30px; text-align: center; }}
                .content {{ background: #f9f9f9; padding: 30px; }}
                .button {{ display: inline-block; background: #27ae60; color: white; padding: 12px 30px; text-decoration: none; border-radius: 5px; margin: 5px; }}
                .footer {{ background: #333; color: white; padding: 20px; text-align: center; font-size: 12px; }}
                .feature {{ background: white; padding: 20px; margin: 10px 0; border-radius: 5px; border-left: 4px solid #667eea; }}
            </style>
        </head>
        <body>
            <div class="container">
                <div class="header">
                    <h1>🎉 Welcome to BIM App!</h1>
                    <p>Your nutrition tracking journey starts here</p>
                </div>
                
                <div class="content">
                    <h2>Hello {user_name}!</h2>
                    
                    <p>Congratulations! Your email has been verified and your BIM App account is now active. We're excited to help you on your Body Intelligence & Meals journey.</p>
                    
                    <h3>🚀 Get Started:</h3>
                    
                    <div class="feature">
                        <h4>📝 Complete Your Profile</h4>
                        <p>Set up your personal information, health goals, and dietary preferences to get personalized recommendations.</p>
                    </div>
                    
                    <div class="feature">
                        <h4>🍎 Track Your Meals</h4>
                        <p>Log your daily meals and monitor your nutritional intake with our comprehensive food database.</p>
                    </div>
                    
                    <div class="feature">
                        <h4>📊 Monitor Progress</h4>
                        <p>View detailed analytics and insights about your nutrition patterns and health metrics.</p>
                    </div>
                    
                    <div class="feature">
                        <h4>🎯 Achieve Your Goals</h4>
                        <p>Whether it's weight loss, muscle gain, or maintaining a healthy lifestyle, we've got you covered.</p>
                    </div>
                    
                    <div style="text-align: center; margin: 30px 0;">
                        <a href="{frontend_url}/profile/create" class="button">Complete Profile</a>
                        <a href="{frontend_url}/dashboard" class="button">Go to Dashboard</a>
                    </div>
                    
                    <p>If you have any questions or need assistance, don't hesitate to reach out to our support team.</p>
                </div>
                
                <div class="footer">
                    <p>&copy; 2025 BIM App. All rights reserved.</p>
                    <p>Need help? Contact us at <a href="mailto:support@bimapp.com" style="color: #667eea;">support@bimapp.com</a></p>
                </div>
            </div>
        </body>
        </html>
        """
        
        text_body = f"""
        Welcome to BIM App!
        
        Hello {user_name}!
        
        Congratulations! Your email has been verified and your BIM App account is now active. We're excited to help you on your Body Intelligence & Meals journey.
        
        Get Started:
        
        📝 Complete Your Profile
        Set up your personal information, health goals, and dietary preferences to get personalized recommendations.
        
        🍎 Track Your Meals
        Log your daily meals and monitor your nutritional intake with our comprehensive food database.
        
        📊 Monitor Progress
        View detailed analytics and insights about your nutrition patterns and health metrics.
        
        🎯 Achieve Your Goals
        Whether it's weight loss, muscle gain, or maintaining a healthy lifestyle, we've got you covered.
        
        Visit: {frontend_url}
        
        If you have any questions or need assistance, don't hesitate to reach out to our support team.
        
        Best regards,
        The BIM App Team
        
        Need help? Contact us at support@bimapp.com
        """
        
        return {"subject": subject, "html": html_body, "text": text_body}
    
    @staticmethod
    def get_password_changed_email(user_name: str, frontend_url: str) -> Dict[str, str]:
        """Generate password changed confirmation email."""
        subject = "Your BIM App Password Has Been Changed"
        
        html_body = f"""
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <title>Password Changed</title>
            <style>
                body {{ font-family: Arial, sans-serif; line-height: 1.6; margin: 0; padding: 0; }}
                .container {{ max-width: 600px; margin: 0 auto; padding: 20px; }}
                .header {{ background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); color: white; padding: 30px; text-align: center; }}
                .content {{ background: #f9f9f9; padding: 30px; }}
                .footer {{ background: #333; color: white; padding: 20px; text-align: center; font-size: 12px; }}
                .security {{ background: #d4edda; border: 1px solid #c3e6cb; padding: 15px; margin: 20px 0; border-radius: 5px; }}
                .alert {{ background: #f8d7da; border: 1px solid #f5c6cb; padding: 15px; margin: 20px 0; border-radius: 5px; }}
            </style>
        </head>
        <body>
            <div class="container">
                <div class="header">
                    <h1>🔒 Password Changed</h1>
                    <p>BIM App Security Notification</p>
                </div>
                
                <div class="content">
                    <h2>Hello {user_name}!</h2>
                    
                    <div class="security">
                        <strong>✅ Confirmed:</strong> Your BIM App password has been successfully changed on {datetime.now().strftime("%B %d, %Y at %I:%M %p UTC")}.
                    </div>
                    
                    <p>Your account security has been updated. You can continue using BIM App with your new password.</p>
                    
                    <div class="alert">
                        <strong>⚠️ Didn't make this change?</strong><br>
                        If you didn't change your password, please contact our support team immediately at <a href="mailto:support@bimapp.com">support@bimapp.com</a>
                    </div>
                    
                    <h3>🛡️ Security Tips:</h3>
                    <ul>
                        <li>Never share your password with anyone</li>
                        <li>Use a unique password for your BIM App account</li>
                        <li>Keep your password secure and private</li>
                        <li>Contact us immediately if you notice any suspicious activity</li>
                    </ul>
                </div>
                
                <div class="footer">
                    <p>&copy; 2025 BIM App. All rights reserved.</p>
                    <p>Need help? Contact us at <a href="mailto:support@bimapp.com" style="color: #667eea;">support@bimapp.com</a></p>
                </div>
            </div>
        </body>
        </html>
        """
        
        text_body = f"""
        Password Changed - BIM App Security Notification
        
        Hello {user_name}!
        
        Your BIM App password has been successfully changed on {datetime.now().strftime("%B %d, %Y at %I:%M %p UTC")}.
        
        Your account security has been updated. You can continue using BIM App with your new password.
        
        ⚠️ Didn't make this change?
        If you didn't change your password, please contact our support team immediately at support@bimapp.com
        
        🛡️ Security Tips:
        - Never share your password with anyone
        - Use a unique password for your BIM App account
        - Keep your password secure and private
        - Contact us immediately if you notice any suspicious activity
        
        Best regards,
        The BIM App Team
        
        Need help? Contact us at support@bimapp.com
        """
        
        return {"subject": subject, "html": html_body, "text": text_body}


class EmailService(BaseService):
    """Service for email operations."""
    
    def __init__(self):
        super().__init__()
        self.email_logs_collection = "email_logs"
        self.provider = settings.email_provider or "smtp"
        self.from_email = settings.email_from_address
        self.from_name = settings.email_from_name
        self.frontend_url = settings.frontend_url
        
        # SMTP Configuration
        self.smtp_host = settings.smtp_host
        self.smtp_port = settings.smtp_port
        self.smtp_username = settings.smtp_username
        self.smtp_password = settings.smtp_password
        
        # SendGrid Configuration
        self.sendgrid_api_key = settings.sendgrid_api_key
    
    def get_collection_name(self) -> str:
        """Return the Firestore collection name."""
        return "email_logs"
    
    def get_model_class(self):
        """Return the Pydantic model class."""
        # EmailService doesn't use a standard model
        return None
    
    async def send_email(
        self,
        to_email: str,
        subject: str,
        html_body: str,
        text_body: str,
        email_type: EmailType,
        user_id: Optional[str] = None,
        retry_count: int = 3
    ) -> bool:
        """
        Send email using configured provider.
        
        Args:
            to_email: Recipient email address
            subject: Email subject
            html_body: HTML email body
            text_body: Plain text email body
            email_type: Type of email being sent
            user_id: Optional user ID for logging
            retry_count: Number of retry attempts
            
        Returns:
            True if email was sent successfully
        """
        attempt = 0
        last_error = None
        
        while attempt < retry_count:
            try:
                if self.provider == "sendgrid":
                    success = await self._send_via_sendgrid(
                        to_email, subject, html_body, text_body
                    )
                else:
                    success = await self._send_via_smtp(
                        to_email, subject, html_body, text_body
                    )
                
                if success:
                    await self._log_email_attempt(
                        user_id, to_email, email_type, "sent", None
                    )
                    logger.info(
                        "Email sent successfully",
                        to_email=to_email,
                        email_type=email_type.value,
                        attempt=attempt + 1
                    )
                    return True
                
            except Exception as e:
                last_error = str(e)
                attempt += 1
                logger.warning(
                    f"Email send attempt {attempt} failed",
                    to_email=to_email,
                    email_type=email_type.value,
                    error=last_error
                )
                
                if attempt < retry_count:
                    await asyncio.sleep(2 ** attempt)  # Exponential backoff
        
        # All attempts failed
        await self._log_email_attempt(
            user_id, to_email, email_type, "failed", last_error
        )
        
        logger.error(
            "Failed to send email after all attempts",
            to_email=to_email,
            email_type=email_type.value,
            attempts=retry_count,
            error=last_error
        )
        
        return False
    
    async def _send_via_smtp(
        self, 
        to_email: str, 
        subject: str, 
        html_body: str, 
        text_body: str
    ) -> bool:
        """Send email via SMTP."""
        try:
            msg = MIMEMultipart('alternative')
            msg['Subject'] = subject
            msg['From'] = f"{self.from_name} <{self.from_email}>"
            msg['To'] = to_email
            
            # Add text and HTML parts
            text_part = MIMEText(text_body, 'plain')
            html_part = MIMEText(html_body, 'html')
            
            msg.attach(text_part)
            msg.attach(html_part)
            
            # Send email
            with smtplib.SMTP(self.smtp_host, self.smtp_port) as server:
                server.starttls()
                server.login(self.smtp_username, self.smtp_password)
                server.send_message(msg)
            
            return True
            
        except Exception as e:
            logger.error(f"SMTP send error: {str(e)}")
            raise ExternalAPIError(f"SMTP send failed: {str(e)}")
    
    async def _send_via_sendgrid(
        self, 
        to_email: str, 
        subject: str, 
        html_body: str, 
        text_body: str
    ) -> bool:
        """Send email via SendGrid API."""
        try:
            url = "https://api.sendgrid.com/v3/mail/send"
            
            headers = {
                "Authorization": f"Bearer {self.sendgrid_api_key}",
                "Content-Type": "application/json"
            }
            
            data = {
                "personalizations": [{"to": [{"email": to_email}]}],
                "from": {"email": self.from_email, "name": self.from_name},
                "subject": subject,
                "content": [
                    {"type": "text/plain", "value": text_body},
                    {"type": "text/html", "value": html_body}
                ]
            }
            
            async with httpx.AsyncClient() as client:
                response = await client.post(url, json=data, headers=headers)
                response.raise_for_status()
            
            return True
            
        except Exception as e:
            logger.error(f"SendGrid send error: {str(e)}")
            raise ExternalAPIError(f"SendGrid send failed: {str(e)}")
    
    async def _log_email_attempt(
        self,
        user_id: Optional[str],
        to_email: str,
        email_type: EmailType,
        status: str,
        error_message: Optional[str]
    ) -> None:
        """Log email attempt to Firestore."""
        try:
            log_doc = {
                "user_id": user_id,
                "to_email": to_email,
                "email_type": email_type.value,
                "status": status,
                "sent_at": datetime.utcnow(),
                "error_message": error_message
            }
            
            doc_ref = self.db.collection(self.email_logs_collection).document()
            await self._run_async_operation(doc_ref.set, log_doc)
            
        except Exception as e:
            logger.error(f"Failed to log email attempt: {str(e)}")
    
    async def send_verification_email(
        self, 
        user_email: str, 
        user_name: str, 
        verification_token: str,
        user_id: Optional[str] = None
    ) -> bool:
        """Send email verification email."""
        verification_link = f"{self.frontend_url}/auth/verify-email?token={verification_token}"
        
        template = EmailTemplate.get_verification_email(
            user_name, verification_link, self.frontend_url
        )
        
        return await self.send_email(
            user_email,
            template["subject"],
            template["html"],
            template["text"],
            EmailType.VERIFICATION,
            user_id
        )
    
    async def send_password_reset_email(
        self, 
        user_email: str, 
        user_name: str, 
        reset_token: str,
        user_id: Optional[str] = None
    ) -> bool:
        """Send password reset email."""
        reset_link = f"{self.frontend_url}/auth/reset-password?token={reset_token}"
        
        template = EmailTemplate.get_password_reset_email(
            user_name, reset_link, self.frontend_url
        )
        
        return await self.send_email(
            user_email,
            template["subject"],
            template["html"],
            template["text"],
            EmailType.PASSWORD_RESET,
            user_id
        )
    
    async def send_welcome_email(
        self, 
        user_email: str, 
        user_name: str,
        user_id: Optional[str] = None
    ) -> bool:
        """Send welcome email after verification."""
        template = EmailTemplate.get_welcome_email(user_name, self.frontend_url)
        
        return await self.send_email(
            user_email,
            template["subject"],
            template["html"],
            template["text"],
            EmailType.WELCOME,
            user_id
        )
    
    async def send_password_changed_email(
        self, 
        user_email: str, 
        user_name: str,
        user_id: Optional[str] = None
    ) -> bool:
        """Send password changed confirmation email."""
        template = EmailTemplate.get_password_changed_email(user_name, self.frontend_url)
        
        return await self.send_email(
            user_email,
            template["subject"],
            template["html"],
            template["text"],
            EmailType.PASSWORD_CHANGED,
            user_id
        )


# Global service instance
email_service = EmailService()