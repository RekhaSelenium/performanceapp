@echo off
REM Stop ECS Task

if not exist "minimal-config.txt" (
    echo Error: minimal-config.txt not found
    pause
    exit /b 1
)

if not exist "current-task.txt" (
    echo Error: No running task found
    pause
    exit /b 1
)

REM Load configuration
for /f "tokens=1,2 delims==" %%a in (minimal-config.txt) do set %%a=%%b
for /f "tokens=1,2 delims==" %%a in (current-task.txt) do set %%a=%%b

echo Stopping task: %TASK_ID%

aws ecs stop-task --cluster %ECS_CLUSTER% --task %TASK_ID% --region %AWS_REGION%

echo Task stopped

del current-task.txt 2>nul

pause

