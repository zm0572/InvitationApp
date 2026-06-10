@echo off
echo Starting .NET 9 InvitationApp API...
echo.
echo Swagger UI: http://localhost:8000/swagger
echo Health Check: http://localhost:8000/health
echo.
dotnet run --urls "http://0.0.0.0:8000"
