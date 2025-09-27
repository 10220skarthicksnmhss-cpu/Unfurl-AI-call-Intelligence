@echo off
echo Installing dependencies...
npm install
echo.
echo Installing Supabase client...
npm install @supabase/supabase-js
echo.
echo Starting development server...
npm run dev
pause