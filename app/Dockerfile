# base image - alpine is small & fast
FROM node:20-alpine

# set working dir in container
WORKDIR /usr/src/app

# copy package files first for docker caching
COPY package*.json ./

# install only prod dependencies
RUN npm ci --only=production

# copy source files
COPY src/ ./src/

# security: run as non-root user
USER node

# expose application port
EXPOSE 3000

# healthcheck to verify container is alive
HEALTHCHECK --interval=5s --timeout=3s --start-period=5s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://localhost:3000/health || exit 1

# start the app
CMD ["node", "src/server.js"]
