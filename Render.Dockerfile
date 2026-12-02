# 1. 最初に publish されたC#資材一式をコピー
COPY --from=build-env /app .

# 2. 置き去りにされていた wwwroot フォルダをコピー
COPY --from=build-env /src/CompanyOrgSystem/wwwroot ./wwwroot

# 3. 【変更】外部ファイルからコピーせず、コンテナ内に直接 start.sh を作成する
RUN printf '#!/bin/bash\n\
cd /app/english-ai-app\n\
uvicorn app:app --host 127.0.0.1 --port 8000 &\n\
cd /app\n\
dotnet CompanyOrgSystem.dll\n' > /app/start.sh && chmod +x /app/start.sh

ENV ASPNETCORE_URLS=http://+:10000
ENTRYPOINT ["/app/start.sh"]
