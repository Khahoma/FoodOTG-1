#!/bin/bash
# Backup uploads directory before deployment
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
if [ -d "public/uploads" ] && [ "$(ls -A public/uploads 2>/dev/null)" ]; then
    zip -r "uploads_backup_$TIMESTAMP.zip" public/uploads/
    echo "✓ Created backup: uploads_backup_$TIMESTAMP.zip"
else
    echo "No uploads to backup"
fi
