FROM node:20-alpine AS build
WORKDIR /app
COPY package*.json /app
RUN npm install
COPY . .
ENV REACT_APP_USER_SERVICE_URL=/
ENV REACT_APP_PRODUCT_SERVICE_URL=/
ENV REACT_APP_CART_SERVICE_URL=/
ENV REACT_APP_ORDER_SERVICE_URL=/
ENV DISABLE_ESLINT_PLUGIN=true
RUN npm run build

FROM nginx:alpine
COPY --from=build /app/build /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 80

