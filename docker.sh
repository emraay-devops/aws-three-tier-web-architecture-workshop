# From project root
docker network create ab3-network 2>/dev/null || true

docker run -d \
  --name mysql \
  --network ab3-network \
  -e MYSQL_ROOT_PASSWORD=password \
  -e MYSQL_DATABASE=ab3 \
  -v ab3_mysql_data:/var/lib/mysql \
  -v "$(pwd)/application-code/mysql/init.sql:/docker-entrypoint-initdb.d/init.sql:ro" \
  mysql:8.0 \
  --default-authentication-plugin=mysql_native_password

echo "Waiting for MySQL..."
until docker exec mysql mysqladmin ping -h localhost -ppassword --silent; do
  sleep 2
done

docker build -t ab3-app-tier ./application-code/app-tier
docker run -d \
  --name app-tier \
  --network ab3-network \
  -e DB_HOST=mysql \
  -e DB_USER=root \
  -e DB_PWD=password \
  -e DB_DATABASE=ab3 \
  -p 4000:4000 \
  ab3-app-tier

docker build \
  --build-arg REACT_APP_API_URL=/api \
  -t ab3-web-tier \
  ./application-code/web-tier
docker run -d \
  --name web-tier \
  --network ab3-network \
  -p 8080:80 \
  ab3-web-tier

echo "Open http://localhost:8080/#/"
