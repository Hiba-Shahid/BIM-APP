"""
Migration utilities and runner.
Provides tools to manage database migrations and data transformations.
"""
import asyncio
import importlib
import os
from datetime import datetime
from typing import List, Dict, Any
import structlog

from ..config import db
from ..utils.exceptions import DatabaseError

logger = structlog.get_logger()


class MigrationRunner:
    """Manages and runs database migrations."""
    
    def __init__(self):
        self.db = db
        self.migrations_collection = db.collection('_migrations')
        self.migrations_dir = os.path.dirname(__file__)
    
    async def get_migration_status(self) -> Dict[str, Any]:
        """Get the status of all migrations."""
        try:
            # Get completed migrations from database
            completed_migrations = {}
            migrations_docs = self.migrations_collection.stream()
            
            for doc in migrations_docs:
                migration_data = doc.to_dict()
                completed_migrations[doc.id] = migration_data
            
            # Get available migration files
            available_migrations = self._get_available_migrations()
            
            # Determine status
            status = {
                'completed': list(completed_migrations.keys()),
                'available': available_migrations,
                'pending': [m for m in available_migrations if m not in completed_migrations],
                'total_completed': len(completed_migrations),
                'total_available': len(available_migrations)
            }
            
            return status
        
        except Exception as e:
            logger.error(f"Error getting migration status: {str(e)}")
            raise DatabaseError(f"Failed to get migration status: {str(e)}")
    
    async def run_migrations(self, target_migration: str = None) -> List[str]:
        """Run pending migrations."""
        try:
            status = await self.get_migration_status()
            pending_migrations = status['pending']
            
            if target_migration:
                # Run only up to target migration
                if target_migration not in status['available']:
                    raise ValueError(f"Migration {target_migration} not found")
                
                target_index = status['available'].index(target_migration)
                pending_migrations = [
                    m for m in pending_migrations 
                    if status['available'].index(m) <= target_index
                ]
            
            if not pending_migrations:
                logger.info("No pending migrations to run")
                return []
            
            logger.info(f"Running {len(pending_migrations)} migrations...")
            
            completed = []
            for migration_name in sorted(pending_migrations):
                try:
                    await self._run_single_migration(migration_name)
                    completed.append(migration_name)
                    logger.info(f"Completed migration: {migration_name}")
                
                except Exception as e:
                    logger.error(f"Migration {migration_name} failed: {str(e)}")
                    raise DatabaseError(f"Migration {migration_name} failed: {str(e)}")
            
            logger.info(f"Successfully completed {len(completed)} migrations")
            return completed
        
        except Exception as e:
            logger.error(f"Error running migrations: {str(e)}")
            raise DatabaseError(f"Failed to run migrations: {str(e)}")
    
    async def rollback_migration(self, migration_name: str) -> bool:
        """Rollback a specific migration (if supported)."""
        try:
            # Load migration module
            module = self._load_migration_module(migration_name)
            
            # Check if rollback function exists
            if not hasattr(module, 'rollback'):
                raise ValueError(f"Migration {migration_name} does not support rollback")
            
            logger.info(f"Rolling back migration: {migration_name}")
            
            # Run rollback function
            await module.rollback()
            
            # Remove from completed migrations
            self.migrations_collection.document(migration_name).delete()
            
            logger.info(f"Successfully rolled back migration: {migration_name}")
            return True
        
        except Exception as e:
            logger.error(f"Error rolling back migration {migration_name}: {str(e)}")
            raise DatabaseError(f"Failed to rollback migration: {str(e)}")
    
    async def _run_single_migration(self, migration_name: str) -> bool:
        """Run a single migration."""
        try:
            # Check if already completed
            migration_doc = self.migrations_collection.document(migration_name).get()
            if migration_doc.exists:
                logger.warning(f"Migration {migration_name} already completed")
                return True
            
            # Load migration module
            module = self._load_migration_module(migration_name)
            
            # Get migration function (try different possible function names)
            migration_func = None
            for func_name in ['run', 'up', 'migrate', 'main']:
                if hasattr(module, func_name):
                    migration_func = getattr(module, func_name)
                    break
            
            if not migration_func:
                raise ValueError(f"No migration function found in {migration_name}")
            
            # Run migration
            start_time = datetime.utcnow()
            await migration_func()
            end_time = datetime.utcnow()
            
            # Record completion
            migration_record = {
                'name': migration_name,
                'completed_at': end_time,
                'duration_seconds': (end_time - start_time).total_seconds(),
                'status': 'completed'
            }
            
            self.migrations_collection.document(migration_name).set(migration_record)
            
            return True
        
        except Exception as e:
            # Record failure
            migration_record = {
                'name': migration_name,
                'attempted_at': datetime.utcnow(),
                'status': 'failed',
                'error': str(e)
            }
            
            self.migrations_collection.document(f"{migration_name}_failed").set(migration_record)
            raise
    
    def _get_available_migrations(self) -> List[str]:
        """Get list of available migration files."""
        migrations = []
        
        for filename in os.listdir(self.migrations_dir):
            if (filename.endswith('.py') and 
                filename.startswith(('001_', '002_', '003_', '004_', '005_', '006_', '007_', '008_', '009_')) and
                filename != '__init__.py'):
                
                migration_name = filename[:-3]  # Remove .py extension
                migrations.append(migration_name)
        
        return sorted(migrations)
    
    def _load_migration_module(self, migration_name: str):
        """Dynamically load a migration module."""
        try:
            module_path = f"backend.migrations.{migration_name}"
            module = importlib.import_module(module_path)
            return module
        
        except ImportError as e:
            raise ValueError(f"Could not load migration module {migration_name}: {str(e)}")


async def backup_collection(collection_name: str, backup_name: str = None) -> str:
    """Create a backup of a Firestore collection."""
    try:
        if not backup_name:
            timestamp = datetime.utcnow().strftime('%Y%m%d_%H%M%S')
            backup_name = f"{collection_name}_backup_{timestamp}"
        
        source_collection = db.collection(collection_name)
        backup_collection = db.collection(f"_backups/{backup_name}")
        
        # Copy all documents
        docs = source_collection.stream()
        doc_count = 0
        
        batch = db.batch()
        for doc in docs:
            backup_doc_ref = backup_collection.document(doc.id)
            batch.set(backup_doc_ref, doc.to_dict())
            doc_count += 1
            
            # Commit batch every 500 documents
            if doc_count % 500 == 0:
                batch.commit()
                batch = db.batch()
        
        # Commit remaining documents
        if doc_count % 500 != 0:
            batch.commit()
        
        # Create backup metadata
        backup_meta = {
            'source_collection': collection_name,
            'backup_name': backup_name,
            'document_count': doc_count,
            'created_at': datetime.utcnow(),
            'status': 'completed'
        }
        
        db.collection('_backup_metadata').document(backup_name).set(backup_meta)
        
        logger.info(f"Backed up {doc_count} documents from {collection_name} to {backup_name}")
        return backup_name
    
    except Exception as e:
        logger.error(f"Error creating backup: {str(e)}")
        raise DatabaseError(f"Failed to create backup: {str(e)}")


async def restore_collection(backup_name: str, target_collection: str = None) -> bool:
    """Restore a collection from backup."""
    try:
        # Get backup metadata
        backup_meta_doc = db.collection('_backup_metadata').document(backup_name).get()
        if not backup_meta_doc.exists:
            raise ValueError(f"Backup {backup_name} not found")
        
        backup_meta = backup_meta_doc.to_dict()
        source_collection = backup_meta['source_collection']
        
        if not target_collection:
            target_collection = source_collection
        
        logger.info(f"Restoring {backup_name} to {target_collection}...")
        
        # Clear target collection first (with confirmation)
        target_ref = db.collection(target_collection)
        target_docs = list(target_ref.stream())
        
        if target_docs:
            logger.warning(f"Target collection {target_collection} has {len(target_docs)} documents")
            logger.warning("This operation will delete existing data!")
            # In production, add confirmation prompt
        
        # Delete existing documents
        batch = db.batch()
        for doc in target_docs:
            batch.delete(doc.reference)
        
        if target_docs:
            batch.commit()
        
        # Restore from backup
        backup_collection_ref = db.collection(f"_backups/{backup_name}")
        backup_docs = backup_collection_ref.stream()
        
        doc_count = 0
        batch = db.batch()
        
        for doc in backup_docs:
            target_doc_ref = target_ref.document(doc.id)
            batch.set(target_doc_ref, doc.to_dict())
            doc_count += 1
            
            # Commit batch every 500 documents
            if doc_count % 500 == 0:
                batch.commit()
                batch = db.batch()
        
        # Commit remaining documents
        if doc_count % 500 != 0:
            batch.commit()
        
        logger.info(f"Restored {doc_count} documents to {target_collection}")
        return True
    
    except Exception as e:
        logger.error(f"Error restoring backup: {str(e)}")
        raise DatabaseError(f"Failed to restore backup: {str(e)}")


# CLI functions for migration management

async def migrate_up(target: str = None):
    """Run migrations up to target (or all pending)."""
    runner = MigrationRunner()
    await runner.run_migrations(target)


async def migrate_status():
    """Show migration status."""
    runner = MigrationRunner()
    status = await runner.get_migration_status()
    
    print("\nMigration Status")
    print("=" * 50)
    print(f"Total available: {status['total_available']}")
    print(f"Total completed: {status['total_completed']}")
    print(f"Pending: {len(status['pending'])}")
    
    if status['pending']:
        print(f"\nPending migrations:")
        for migration in status['pending']:
            print(f"  - {migration}")
    
    if status['completed']:
        print(f"\nCompleted migrations:")
        for migration in status['completed']:
            print(f"  ✓ {migration}")


async def migrate_rollback(migration: str):
    """Rollback a specific migration."""
    runner = MigrationRunner()
    await runner.rollback_migration(migration)


if __name__ == "__main__":
    import sys
    
    if len(sys.argv) < 2:
        print("Usage: python migration_runner.py <command> [args]")
        print("Commands: status, up [target], rollback <migration>")
        sys.exit(1)
    
    command = sys.argv[1]
    
    if command == "status":
        asyncio.run(migrate_status())
    elif command == "up":
        target = sys.argv[2] if len(sys.argv) > 2 else None
        asyncio.run(migrate_up(target))
    elif command == "rollback":
        if len(sys.argv) < 3:
            print("Error: migration name required for rollback")
            sys.exit(1)
        migration = sys.argv[2]
        asyncio.run(migrate_rollback(migration))
    else:
        print(f"Unknown command: {command}")
        sys.exit(1)