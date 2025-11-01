FROM ethereum/solc:0.6.10 AS build-deps

FROM node:13-slim
COPY --from=build-deps /usr/bin/solc /usr/bin/solc
RUN chmod +x /usr/bin/solc

WORKDIR /usr/src/app
USER node