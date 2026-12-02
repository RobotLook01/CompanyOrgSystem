# --- 1. ビルドステージ ---
FROM public.ecr.aws/sam/build-dotnet8:latest AS build-env
WORKDIR /src
COPY . .
RUN mkdir -p CompanyOrgSystem && \
    mv Controllers CompanyOrgSystem/ 2>/dev/null || true && \
    mv Views CompanyOrgSystem/ 2>/dev/null || true && \
    mv Models CompanyOrgSystem/ 2>/dev/null || true && \
    mv wwwroot CompanyOrgSystem/ 2>/dev/null || true && \
    mv Properties CompanyOrgSystem/ 2>/dev/null || true && \
    mv Program.cs CompanyOrgSystem/ 2>/dev/null || true && \
    mv appsettings.json CompanyOrgSystem/ 2>/dev/null || true && \
    mv libman.json CompanyOrgSystem/ 2>/dev/null || true && \
    mv CompanyOrgSystem.csproj CompanyOrgSystem/ 2>/dev/null || true

WORKDIR /src/CompanyOrgSystem
RUN dotnet restore "CompanyOrgSystem.csproj"
RUN dotnet publish "CompanyOrgSystem.csproj" -c Release -o /app -p:ErrorOnDuplicatePublishOutputFiles=false

# --- 2. 実行ステージ（microsoft.com を使わず同じAWSイメージを使用） ---
FROM public.ecr.aws/sam/build-dotnet8:latest AS runtime
WORKDIR /app

# git で english-ai-app を取得し、最初から入っている Python3 で仮想環境を作成
RUN git clone https://github.com /app/english-ai-app && \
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
