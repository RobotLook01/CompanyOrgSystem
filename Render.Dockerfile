# --- 1. ビルドステージ ---
FROM public.ecr.aws/sam/build-dotnet8:latest AS build-env
WORKDIR /src
COPY . .

RUN mkdir -p CompanyOrgSystem && \
    mv Controllers Views Models wwwroot Properties Program.cs appsettings.json libman.json CompanyOrgSystem.csproj CompanyOrgSystem/ 2>/dev/null || true

WORKDIR /src/CompanyOrgSystem
RUN dotnet restore "CompanyOrgSystem.csproj" && \
    dotnet publish "CompanyOrgSystem.csproj" -c Release -o /app -p:ErrorOnDuplicatePublishOutputFiles=false

# --- 2. 実行ステージ ---
FROM public.ecr.aws/sam/build-dotnet8:latest AS runtime
WORKDIR /app

RUN HOST="github.com" && \
    REPO="RobotLook01/english-ai-app.git" && \
    git clone "https://${HOST}/${REPO}" /app/english-ai-app && \
    python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install --upgrade pip && \
    /opt/venv/bin/pip install --no-cache-dir -r /app/english-ai-app/requirements.txt

ENV PATH="/opt/venv/bin:$PATH"

COPY --from=build-env /app .
COPY --from=build-env /src/CompanyOrgSystem/wwwroot ./wwwroot

RUN printf '#!/bin/bash\n\
cd /app/english-ai-app\n\
streamlit run app2.py --server.port 8000 --server.address 127.0.0.1 --server.baseUrlPath /english --server.enableCORS false --server.enableXsrfProtection false &\n\
cd /app\n\
dotnet CompanyOrgSystem.dll\n' > /app/start.sh && chmod +x /app/start.sh

#RUN printf '#!/bin/bash\n\
#cd /app/english-ai-app\n\
#uvicorn app:app --host 127.0.0.1 --port 8000 &\n\
#cd /app\n\
#dotnet CompanyOrgSystem.dll\n' > /app/start.sh && chmod +x /app/start.sh

ENV ASPNETCORE_URLS=http://+:10000
ENTRYPOINT ["/app/start.sh"]
