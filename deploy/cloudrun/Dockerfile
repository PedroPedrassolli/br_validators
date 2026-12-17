FROM debian:trixie-slim AS comprimido
RUN apt-get update && apt-get install -y --no-install-recommends brotli && rm -rf /var/lib/apt/lists/*
COPY public /public
RUN find /public -type f -regex '.*\.\(html\|js\|mjs\|css\|svg\|txt\|json\|xml\)' \
    -exec brotli --keep --best {} + -exec gzip --keep --best {} +

FROM ruby:3.3-slim
RUN gem install webrick --version "~> 1.9" --no-document
WORKDIR /app
COPY lib lib
COPY api api
COPY --from=comprimido /public public
COPY deploy/cloudrun/cabecalhos.json deploy/cloudrun/servidor.rb ./
ENV PORT=8080
EXPOSE 8080
CMD ["ruby", "servidor.rb", "public"]
