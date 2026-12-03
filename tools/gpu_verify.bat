@echo off
rem One-command GPU verification (Windows, RTX 5060 Ti). Quick by default; pass --mode full for the long run.
cd /d "%~dp0.."
py -3.10 tools\gpu_verify.py %*
