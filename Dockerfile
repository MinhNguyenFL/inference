# --- Stage 1: Builder Stage (for installing dependencies) ---
    FROM python:3.11-slim AS builder

    # Set up uv as a package manager inside the builder
    # Copying the uv binary is often faster/cleaner than installing it via pip/apt
    COPY --from=ghcr.io/astral-sh/uv:latest /uv /usr/local/bin/
    
    # Set the working directory
    WORKDIR /app
    
    # Set env vars to enable bytecode compilation and copy mode for uv
    ENV UV_COMPILE_BYTECODE=1 \
        UV_LINK_MODE=copy
    
    # Copy only the dependency files first for optimal caching
    # pyproject.toml is where uv finds your project info and dependencies
    # uv.lock is the frozen list of dependencies for reproducible builds
    COPY pyproject.toml uv.lock ./
    
    # Install dependencies into a virtual environment using the lock file
    # Using cache mounts speeds up builds significantly across different projects
    RUN --mount=type=cache,target=/root/.cache/uv \
        uv sync --frozen --no-install-project
    
    # Copy the rest of your application code
    COPY . .
    
    # Run one final sync to install the project itself (if it's a package)
    # If your project is a simple script, you might skip this line
    RUN --mount=type=cache,target=/root/.cache/uv \
        uv sync --frozen
    
    # --- Stage 2: Runtime Stage (for running the app) ---
    # Use a minimal base image for the final deployment
    FROM python:3.11-slim AS runtime
    
    # Set up the environment path to include the virtual environment binaries
    # This ensures that tools like uvicorn, installed via uv, are runnable
    ENV PATH="/app/.venv/bin:$PATH" \
        PYTHONUNBUFFERED=1
    
    # Create a non-root user for security
    RUN groupadd -g 1001 appgroup && \
        useradd -u 1001 -g appgroup -m -d /app -s /bin/false appuser
        
    # Set the working directory to where the app will run
    WORKDIR /app
    
    # Copy the application and its virtual environment from the builder stage
    # This includes all the installed dependencies
    COPY --from=builder --chown=appuser:appgroup /app /app
    
    # Switch to the non-root user
    USER appuser
    
    # Expose the port your server will listen on (8000 is common for uvicorn)
    EXPOSE 8000
    
    # Set the command to run your inference application
    # Replace 'main:app' with the actual path to your FastAPI application instance
    # Use the exec form (list of strings) for proper signal handling
    CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]