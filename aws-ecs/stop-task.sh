#!/bin/bash

# Load configuration
if [ ! -f "minimal-config.txt" ]; then
    echo "Error: minimal-config.txt not found"
    exit 1
fi

if [ ! -f "current-task.txt" ]; then
    echo "Error: No running task found"
    exit 1
fi

source minimal-config.txt
source current-task.txt

echo "Stopping task: $TASK_ID"

aws ecs stop-task \
    --cluster $ECS_CLUSTER \
    --task $TASK_ID \
    --region $AWS_REGION

echo "✓ Task stopped"

# Remove current task file
rm -f current-task.txt

