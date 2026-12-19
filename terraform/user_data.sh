#!/bin/bash
set -eux
apt-get update -y
apt-get install -y docker.io
systemctl enable --now docker

docker network create shop-net
docker run -d --name mongo --network shop-net --restart unless-stopped mongo:7

docker run -d --name user-service --network shop-net --restart unless-stopped -e MONGODB_URI=mongodb://mongo:27017/ecommerce_users -e JWT_SECRET=$(openssl rand -hex 32) ${dockerhub_user}/user-service:v1
docker run -d --name product-service --network shop-net --restart unless-stopped -e MONGODB_URI=mongodb://mongo:27017/ecommerce_products ${dockerhub_user}/product-service:v1
docker run -d --name cart-service --network shop-net --restart unless-stopped -e MONGODB_URI=mongodb://mongo:27017/ecommerce_carts -e PRODUCT_SERVICE_URL=http://product-service:3002 ${dockerhub_user}/cart-service:v1
docker run -d --name order-service --network shop-net --restart unless-stopped -e MONGODB_URI=mongodb://mongo:27017/ecommerce_orders -e CART_SERVICE_URL=http://cart-service:3003 -e PRODUCT_SERVICE_URL=http://product-service:3002 -e USER_SERVICE_URL=http://user-service:3001 ${dockerhub_user}/order-service:v1
docker run -d --name frontend --network shop-net --restart unless-stopped -p 80:80 ${dockerhub_user}/frontend:v1