"""
Base service class for Firebase operations.
Provides common functionality for all service classes.
"""
from abc import ABC, abstractmethod
from typing import Any, Dict, List, Optional, Type, TypeVar, Union
from datetime import datetime
from functools import partial
from google.cloud.firestore import Client, DocumentReference, CollectionReference, Query
from google.cloud.firestore import Transaction, WriteBatch
from pydantic import BaseModel
import structlog

# Database access now handled directly via Supabase client
# from config import get_db  # Firebase removed
from utils.exceptions import ValidationError, NotFoundError, DatabaseError

logger = structlog.get_logger()

T = TypeVar('T', bound=BaseModel)


class BaseService(ABC):
    """Base service class for Supabase database operations."""
    
    def __init__(self):
        """Initialize the base service."""
        # Supabase client will be accessed directly in each service
        # No need for shared db instance
        pass
    
    def get_table_name(self) -> str:
        """Return the Supabase table name for this service."""
        # Default implementation returns empty string
        # Override in subclasses that need it
        return ""
    
    @abstractmethod
    def get_model_class(self) -> Type[T]:
        """Return the Pydantic model class for this service."""
        pass
    
    def _to_dict(self, model: BaseModel) -> Dict[str, Any]:
        """Convert Pydantic model to Firestore-compatible dict."""
        data = model.dict()
        # Convert datetime objects to Firestore timestamps
        for key, value in data.items():
            if isinstance(value, datetime):
                data[key] = value
        return data
    
    def _from_dict(self, data: Dict[str, Any], doc_id: Optional[str] = None) -> T:
        """Convert Firestore document data to Pydantic model."""
        try:
            # Add document ID to data if needed
            if doc_id and 'id' not in data:
                # Some models might expect different ID field names
                id_field = self._get_id_field_name()
                data[id_field] = doc_id
            
            model_class = self.get_model_class()
            return model_class(**data)
        except Exception as e:
            logger.error(f"Error converting document to model: {str(e)}", data=data)
            raise ValidationError(f"Invalid document format: {str(e)}")
    
    def _get_id_field_name(self) -> str:
        """Get the ID field name for the model (override in subclasses if needed)."""
        return 'id'
    
    async def create(self, model: T, doc_id: Optional[str] = None) -> str:
        """Create a new document in Firestore."""
        try:
            data = self._to_dict(model)
            
            if doc_id:
                # Use provided document ID
                doc_ref = self.collection.document(doc_id)
                doc_ref.set(data)
                logger.info(f"Created document with ID: {doc_id}", collection=self.collection_name)
                return doc_id
            else:
                # Let Firestore generate the ID
                doc_ref = self.collection.add(data)[1]
                logger.info(f"Created document with ID: {doc_ref.id}", collection=self.collection_name)
                return doc_ref.id
        
        except Exception as e:
            logger.error(f"Error creating document: {str(e)}", collection=self.collection_name)
            raise DatabaseError(f"Failed to create document: {str(e)}")
    
    async def get_by_id(self, doc_id: str) -> Optional[T]:
        """Get a document by ID."""
        try:
            doc_ref = self.collection.document(doc_id)
            doc = doc_ref.get()
            
            if not doc.exists:
                return None
            
            return self._from_dict(doc.to_dict(), doc.id)
        
        except Exception as e:
            logger.error(f"Error getting document: {str(e)}", doc_id=doc_id, collection=self.collection_name)
            raise DatabaseError(f"Failed to get document: {str(e)}")
    
    async def update(self, doc_id: str, updates: Dict[str, Any]) -> bool:
        """Update a document in Firestore."""
        try:
            doc_ref = self.collection.document(doc_id)
            
            # Check if document exists
            if not doc_ref.get().exists:
                raise NotFoundError(f"Document {doc_id} not found")
            
            # Add update timestamp
            updates['updated_at'] = datetime.utcnow()
            
            doc_ref.update(updates)
            logger.info(f"Updated document: {doc_id}", collection=self.collection_name)
            return True
        
        except NotFoundError:
            raise
        except Exception as e:
            logger.error(f"Error updating document: {str(e)}", doc_id=doc_id, collection=self.collection_name)
            raise DatabaseError(f"Failed to update document: {str(e)}")
    
    async def delete(self, doc_id: str) -> bool:
        """Delete a document from Firestore."""
        try:
            doc_ref = self.collection.document(doc_id)
            
            # Check if document exists
            if not doc_ref.get().exists:
                raise NotFoundError(f"Document {doc_id} not found")
            
            doc_ref.delete()
            logger.info(f"Deleted document: {doc_id}", collection=self.collection_name)
            return True
        
        except NotFoundError:
            raise
        except Exception as e:
            logger.error(f"Error deleting document: {str(e)}", doc_id=doc_id, collection=self.collection_name)
            raise DatabaseError(f"Failed to delete document: {str(e)}")
    
    async def list_all(self, limit: Optional[int] = None, order_by: Optional[str] = None) -> List[T]:
        """List all documents in the collection."""
        try:
            query = self.collection
            
            if order_by:
                query = query.order_by(order_by)
            
            if limit:
                query = query.limit(limit)
            
            docs = query.stream()
            results = []
            
            for doc in docs:
                results.append(self._from_dict(doc.to_dict(), doc.id))
            
            logger.info(f"Retrieved {len(results)} documents", collection=self.collection_name)
            return results
        
        except Exception as e:
            logger.error(f"Error listing documents: {str(e)}", collection=self.collection_name)
            raise DatabaseError(f"Failed to list documents: {str(e)}")
    
    async def query(
        self,
        filters: List[tuple] = None,
        order_by: Optional[str] = None,
        limit: Optional[int] = None,
        offset: Optional[int] = None
    ) -> List[T]:
        """Query documents with filters."""
        try:
            query = self.collection
            
            # Apply filters
            if filters:
                for field, operator, value in filters:
                    query = query.where(field, operator, value)
            
            # Apply ordering
            if order_by:
                query = query.order_by(order_by)
            
            # Apply offset
            if offset:
                query = query.offset(offset)
            
            # Apply limit
            if limit:
                query = query.limit(limit)
            
            docs = query.stream()
            results = []
            
            for doc in docs:
                results.append(self._from_dict(doc.to_dict(), doc.id))
            
            logger.info(f"Query returned {len(results)} documents", collection=self.collection_name)
            return results
        
        except Exception as e:
            logger.error(f"Error querying documents: {str(e)}", collection=self.collection_name)
            raise DatabaseError(f"Failed to query documents: {str(e)}")
    
    async def batch_create(self, models: List[T], doc_ids: Optional[List[str]] = None) -> List[str]:
        """Create multiple documents in a batch operation."""
        try:
            batch = self.db.batch()
            created_ids = []
            
            for i, model in enumerate(models):
                data = self._to_dict(model)
                
                if doc_ids and i < len(doc_ids):
                    doc_id = doc_ids[i]
                    doc_ref = self.collection.document(doc_id)
                else:
                    doc_ref = self.collection.document()
                    doc_id = doc_ref.id
                
                batch.set(doc_ref, data)
                created_ids.append(doc_id)
            
            batch.commit()
            logger.info(f"Batch created {len(created_ids)} documents", collection=self.collection_name)
            return created_ids
        
        except Exception as e:
            logger.error(f"Error in batch create: {str(e)}", collection=self.collection_name)
            raise DatabaseError(f"Failed to batch create: {str(e)}")
    
    async def batch_update(self, updates: List[tuple]) -> bool:
        """Update multiple documents in a batch operation.
        
        Args:
            updates: List of (doc_id, update_data) tuples
        """
        try:
            batch = self.db.batch()
            
            for doc_id, update_data in updates:
                doc_ref = self.collection.document(doc_id)
                update_data['updated_at'] = datetime.utcnow()
                batch.update(doc_ref, update_data)
            
            batch.commit()
            logger.info(f"Batch updated {len(updates)} documents", collection=self.collection_name)
            return True
        
        except Exception as e:
            logger.error(f"Error in batch update: {str(e)}", collection=self.collection_name)
            raise DatabaseError(f"Failed to batch update: {str(e)}")
    
    async def count(self, filters: List[tuple] = None) -> int:
        """Count documents in the collection."""
        try:
            query = self.collection
            
            # Apply filters
            if filters:
                for field, operator, value in filters:
                    query = query.where(field, operator, value)
            
            # Get count using aggregation query (Firestore feature)
            # Note: This requires Firestore to support count aggregation
            docs = list(query.stream())
            count = len(docs)
            
            logger.info(f"Counted {count} documents", collection=self.collection_name)
            return count
        
        except Exception as e:
            logger.error(f"Error counting documents: {str(e)}", collection=self.collection_name)
            raise DatabaseError(f"Failed to count documents: {str(e)}")
    
    def get_document_reference(self, doc_id: str) -> DocumentReference:
        """Get a document reference for transactions."""
        return self.collection.document(doc_id)
    
    def get_collection_reference(self) -> CollectionReference:
        """Get the collection reference."""
        return self.collection

    async def _run_async_operation(self, operation, *args, **kwargs):
        """
        Run a Firebase operation asynchronously.
        
        This method wraps Firebase operations to handle them in an async context
        since Firebase operations are typically synchronous.
        
        Uses functools.partial to handle keyword arguments properly with run_in_executor.
        """
        try:
            import asyncio
            loop = asyncio.get_event_loop()
            
            # Use partial to bind keyword arguments since run_in_executor only accepts positional args
            if kwargs:
                func = partial(operation, *args, **kwargs)
                return await loop.run_in_executor(None, func)
            else:
                return await loop.run_in_executor(None, operation, *args)
        except Exception as e:
            logger.error(f"Error running async operation: {str(e)}")
            raise DatabaseError(f"Database operation failed: {str(e)}")