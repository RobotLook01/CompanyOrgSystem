# --- 1. ビルドステージ（省略） ---
FROM public.ecr.aws/sam/build-dotnet8:latest AS build-env
WORKDIR /src
COPY . .
# (中略：プロジェクトファイルの配置設定)

WORKDIR /src/CompanyOrgSystem
RUN dotnet restore "CompanyOrgSystem.csproj"
RUN dotnet publish "CompanyOrgSystem.csproj" -c Release -o /app -p:ErrorOnDuplicatePublishOutputFiles=false

# --- 2. 実行ステージ ---
FROM public.ecr.aws/sam/build-dotnet8:latest AS runtime
WORKDIR /app

# ブラウザにURLを書き換えられないよう、文字列を分割して結合する
RUN HOST="github.com" && \
    REPO="RobotLook01/english-ai-app.git" && \
    git clone "https://${HOST}/${REPO}" /app/english-ai-app && \
    python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir -r /app/english-ai-app/requirements.txt

ENV PATH="/opt/venv/bin:$PATH"
COPY --from=build-env /app .
COPY --from=build-env /src/CompanyOrgSystem/wwwroot ./wwwroot

RUN printf '#!/bin/bash\n\
cd /app/english-ai-app\n\
uvicorn app:app --host 127.0.0.1 --port 8000 &\n\
cd /app\n\
dotnet CompanyOrgSystem.dll\n' > /app/start.sh && chmod +x /app/start.sh

ENV ASPNETCORE_URLS=http://+:10000
ENTRYPOINT ["/app/start.sh"]
