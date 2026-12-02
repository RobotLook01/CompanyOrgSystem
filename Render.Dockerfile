# --- 1. ビルドステージ（既存のC#ビルド処理をそのまま維持） ---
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


# --- 2. 実行ステージ（Debianベースなので apt-get が使えます） ---
FROM mcr.microsoft.com/dotnet/aspnet:8.0 AS runtime
WORKDIR /app

USER root

# 既存のライブラリ + git + Python環境をまとめてインストール
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        libgssapi-krb5-2 \
        ca-certificates \
        git \
        python3 \
        python3-pip \
        python3-venv && \
    rm -rf /var/lib/apt/lists/*

# GitHubから english-ai-app をクローンして仮想環境にライブラリを入れる
RUN git clone https://github.com /app/english-ai-app && \
    python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir -r /app/english-ai-app/requirements.txt

# 仮想環境のPythonを優先して使うようにパスを通す
ENV PATH="/opt/venv/bin:$PATH"

# 1. 最初に publish されたC#資材一式をコピー
COPY --from=build-env /app .

# 2. 置き去りにされていた wwwroot フォルダをコピー
COPY --from=build-env /src/CompanyOrgSystem/wwwroot ./wwwroot

# 3. 同時起動スクリプト（start.sh）をコピーして改行コード変換・実行権限付与
COPY start.sh /app/start.sh
RUN sed -i 's/\r$//' /app/start.sh && chmod +x /app/start.sh

ENV ASPNETCORE_URLS=http://+:10000
ENTRYPOINT ["/app/start.sh"]
