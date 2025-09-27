@echo off
echo ========================================
echo Debugging Unfurl Doc Application Startup
echo ========================================
echo.

echo Current directory:
cd
echo.

echo Checking if package.json exists:
if exist package.json (
    echo ✓ package.json found
) else (
    echo ✗ package.json NOT found
    pause
    exit /b 1
)
echo.

echo Checking if node_modules exists:
if exist node_modules (
    echo ✓ node_modules found
) else (
    echo ✗ node_modules NOT found - Installing dependencies...
    npm install
)
echo.

echo Checking Node.js version:
node --version
echo.

echo Checking npm version:
npm --version
echo.

echo Installing missing dependencies...
npm install @supabase/supabase-js --save
echo.

echo Checking if .env.local exists:
if exist .env.local (
    echo ✓ .env.local found
) else (
    echo ✗ .env.local NOT found
)
echo.

echo Attempting to start development server...
echo If this fails, check the error messages above.
echo.
npm run dev

pause