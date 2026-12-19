# Deploying a Node.js E-commerce Application with Terraform and Docker

An e-commerce application with four Node.js backend services and a React frontend, containerised with Docker, published to Docker Hub and deployed to AWS EC2 with Terraform.

## What was done

- Wrote a Dockerfile for each of the four backend services and the frontend
- Added an nginx configuration that serves the React build and forwards `/api` requests to the backends
- Built and tested all containers locally on one Docker network, with MongoDB
- Pushed the five images to Docker Hub
- Provisioned the network, security group and EC2 instance with Terraform
- Deployed the containers automatically on first boot with a user-data script

## 1. Architecture

```
Browser → port 80 → nginx (frontend) → user-service    :3001 ┐
                                     → product-service :3002 ├→ MongoDB :27017
                                     → cart-service    :3003 │
                                     → order-service   :3004 ┘
```

All six containers run on one EC2 instance (Ubuntu 22.04, t3.small) on a Docker network called `shop-net`. Terraform creates a VPC, public subnet, internet gateway, route table, security group and the instance.

| Port | Open to |
|---|---|
| 80 | Everyone |
| 22 | My IP address only |
| 3001–3004 | Members of the same security group only |

## 2. Project structure

```
.
├── backend/
│   ├── user-service/       # Dockerfile, server.js  (port 3001)
│   ├── product-service/    # Dockerfile, server.js  (port 3002)
│   ├── cart-service/       # Dockerfile, server.js  (port 3003)
│   └── order-service/      # Dockerfile, server.js  (port 3004)
├── frontend/
│   ├── Dockerfile          # builds React, serves it with nginx
│   ├── nginx.conf          # static files and API forwarding
│   ├── .dockerignore
│   ├── public/
│   └── src/
├── terraform/
│   ├── providers.tf        # AWS provider, us-east-1
│   ├── main.tf             # VPC, subnet, routing, security group, EC2
│   ├── variables.tf
│   ├── outputs.tf
│   └── user_data.sh        # installs Docker and starts the containers
├── screenshots/
└── README.md
```

## 3. Prerequisites

- AWS account with the AWS CLI configured
- Terraform, Docker Desktop and a Docker Hub account
- An EC2 key pair named `shop-key` in `us-east-1`

Create the key pair once. It is saved outside the repository:

```powershell
New-Item -ItemType Directory -Force -Path "$HOME\.ssh"
aws ec2 create-key-pair --region us-east-1 --key-name shop-key --query KeyMaterial --output text | Out-File -Encoding ascii "$HOME\.ssh\shop-key.pem"
```

## 4. Build and push the Docker images

```powershell
docker build -t shaikhniraj/user-service:v1 .\backend\user-service
docker push shaikhniraj/user-service:v1

docker build -t shaikhniraj/product-service:v1 .\backend\product-service
docker push shaikhniraj/product-service:v1

docker build -t shaikhniraj/cart-service:v1 .\backend\cart-service
docker push shaikhniraj/cart-service:v1

docker build -t shaikhniraj/order-service:v1 .\backend\order-service
docker push shaikhniraj/order-service:v1

docker build -t shaikhniraj/frontend:v1 .\frontend
docker push shaikhniraj/frontend:v1
```

### Test locally before deploying

The pushed images can be run together on one Docker network:

```powershell
docker network create shop-net
docker run -d --name mongo --network shop-net mongo:7
docker run -d --name user-service --network shop-net -e MONGODB_URI=mongodb://mongo:27017/ecommerce_users -e JWT_SECRET=local-test-only shaikhniraj/user-service:v1
docker run -d --name product-service --network shop-net -e MONGODB_URI=mongodb://mongo:27017/ecommerce_products shaikhniraj/product-service:v1
docker run -d --name cart-service --network shop-net -e MONGODB_URI=mongodb://mongo:27017/ecommerce_carts -e PRODUCT_SERVICE_URL=http://product-service:3002 shaikhniraj/cart-service:v1
docker run -d --name order-service --network shop-net -e MONGODB_URI=mongodb://mongo:27017/ecommerce_orders -e CART_SERVICE_URL=http://cart-service:3003 -e PRODUCT_SERVICE_URL=http://product-service:3002 -e USER_SERVICE_URL=http://user-service:3001 shaikhniraj/order-service:v1
docker run -d --name frontend --network shop-net -p 8080:80 shaikhniraj/frontend:v1
docker ps
```

Open `http://localhost:8080` for the application and `http://localhost:8080/api/products` for a backend response.

Result of the local test:

![Containers running locally](screenshots/local-containers.png)

![Application on localhost](screenshots/local-app.png)

Remove the test containers afterwards:

```powershell
docker rm -f frontend order-service cart-service product-service user-service mongo
docker network rm shop-net
```

## 5. Deploy with Terraform

Create `terraform/terraform.tfvars`:

```hcl
my_ip          = "YOUR_PUBLIC_IP/32"
dockerhub_user = "your dockerhub username"
```

```powershell
terraform -chdir=terraform init
terraform -chdir=terraform plan
terraform -chdir=terraform apply
```

The `user_data.sh` script installs Docker, pulls the images and starts the containers. The `api_url` output shows the application address.

## 6. Verify the deployment

- Open the `api_url` address to see the shop
- Open `/api/products` on the same address to check the backend
- On the server, run `sudo docker ps` to see all six containers

### Deployment

**Terraform resources and output**

![Terraform resources and output](screenshots/apply.png)

**EC2 instance and security group**

![EC2 instance and security group](screenshots/aws.png)

**Running containers**

![Running containers](screenshots/containers.png)

**Docker Hub repositories**

![Docker Hub repositories](screenshots/dockerhub.png)

### Application

**Home page**

![Home page](screenshots/app.png)

**Products page before adding data**

![Products page before adding data](screenshots/products.png)

**Products API response before adding data**

![Products API response before adding data](screenshots/api.png)

### Logged-in user

**Home page after login**

![Home page after login](screenshots/logged-in-home.jpg)

**Profile**

![Profile](screenshots/profile.jpg)

**Empty cart**

![Empty cart](screenshots/cart.jpg)

**Orders**

![Orders](screenshots/orders.jpg)

**Product listed**

![Product listed](screenshots/product-listed.jpg)

**Cart with an item**

![Cart with an item](screenshots/cart-with-item.jpg)

**Checkout form**

![Checkout form](screenshots/checkout.jpg)

## 7. Clean up

```powershell
terraform -chdir=terraform destroy
```

## 8. Limitations

- HTTP only, with no TLS
- A single server, so no high availability
- MongoDB data is lost when the server is destroyed

## 9. Known application issues (not deployment related)

- Placing an order fails with "Server error". In `order-service/models/Order.js`, the order number and item totals are set after Mongoose has already checked for them.
- Products and categories can be created without logging in.
