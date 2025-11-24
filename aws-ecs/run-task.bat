@echo off
REM Run ECS Task

if not exist "minimal-config.txt" (
    echo Error: minimal-config.txt not found. Run minimal-deploy.bat first
    pause
    exit /b 1
)

REM Load configuration
for /f "tokens=1,2 delims==" %%a in (minimal-config.txt) do set %%a=%%b

echo Running ECS task...
echo Cluster: %ECS_CLUSTER%
echo Task: %TASK_FAMILY%
echo.

REM Run the task
for /f "tokens=*" %%i in ('aws ecs run-task --cluster %ECS_CLUSTER% --launch-type FARGATE --task-definition %TASK_FAMILY% --network-configuration "awsvpcConfiguration={subnets=[%SUBNET%],securityGroups=[%SECURITY_GROUP%],assignPublicIp=ENABLED}" --region %AWS_REGION% --query "tasks[0].taskArn" --output text') do set TASK_ARN=%%i

if "%TASK_ARN%"=="" (
    echo Error: Failed to run task
    pause
    exit /b 1
)

echo Task started: %TASK_ARN%
echo.
echo Waiting for task to start (30 seconds)...
timeout /t 30 /nobreak >nul

REM Get task ID
for /f "tokens=3 delims=/" %%a in ("%TASK_ARN%") do set TASK_ID=%%a

REM Save task info
(
echo TASK_ID=%TASK_ID%
echo TASK_ARN=%TASK_ARN%
) > current-task.txt

echo.
echo Task is starting... Run get-task-ip.bat in a minute to get the public IP
echo.
pause

