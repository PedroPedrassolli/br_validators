FROM ruby:3.3-slim
RUN gem install webrick --version "~> 1.9" --no-document
WORKDIR /app
COPY lib lib
COPY api api
COPY public public
COPY deploy/cloudrun/cabecalhos.json deploy/cloudrun/servidor.rb ./
ENV PORT=8080
EXPOSE 8080
CMD ["ruby", "servidor.rb", "public"]
