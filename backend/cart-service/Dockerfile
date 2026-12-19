FROM node:20-alpine 
WORKDIR /app
COPY package*.json /app
RUN npm install --omit=dev
COPY . .
EXPOSE 3003
CMD ["node", "server.js"]    



