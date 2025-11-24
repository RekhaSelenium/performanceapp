@echo off
REM Get Task Public IP

if not exist "minimal-config.txt" (
    echo Error: minimal-config.txt not found
    pause
    exit /b 1
)

if not exist "current-task.txt" (
    echo Error: No running task found. Run run-task.bat first
    pause
    exit /b 1
)

REM Load configuration
for /f "tokens=1,2 delims==" %%a in (minimal-config.txt) do set %%a=%%b
for /f "tokens=1,2 delims==" %%a in (current-task.txt) do set %%a=%%b

echo Checking task status...
echo.

REM Get ENI ID and status
for /f "tokens=*" %%i in ('aws ecs describe-tasks --cluster %ECS_CLUSTER% --tasks %TASK_ARN% --region %AWS_REGION% --query "tasks[0].attachments[0].details[?name=='networkInterfaceId'].value" --output text') do set ENI_ID=%%i
for /f "tokens=*" %%i in ('aws ecs describe-tasks --cluster %ECS_CLUSTER% --tasks %TASK_ARN% --region %AWS_REGION% --query "tasks[0].lastStatus" --output text') do set TASK_STATUS=%%i

echo Task Status: %TASK_STATUS%

if "%TASK_STATUS%" NEQ "RUNNING" (
    echo Task is not yet running. Wait a moment and try again.
    pause
    exit /b 0
)

if not "%ENI_ID%"=="" (
    for /f "tokens=*" %%i in ('aws ec2 describe-network-interfaces --network-interface-ids %ENI_ID% --region %AWS_REGION% --query "NetworkInterfaces[0].Association.PublicIp" --output text') do set PUBLIC_IP=%%i
    
    if not "%PUBLIC_IP%"=="" (
        if not "%PUBLIC_IP%"=="None" (
            echo.
            echo ==========================================
            echo Your application is running!
            echo ==========================================
            echo.
            echo Access your application at:
            echo http://%PUBLIC_IP%:3000
            echo.
            echo API Health Check:
            echo http://%PUBLIC_IP%:3000/health
            echo.
            echo To stop the task: stop-task.bat
            echo.
        ) else (
            echo Public IP not yet assigned
        )
    ) else (
        echo Public IP not yet assigned
    )
) else (
    echo Network interface not found
)

pause

