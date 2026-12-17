FROM node:22-alpine AS build

WORKDIR /app

COPY package*.json ./

RUN npm install --omit=dev

COPY . .

FROM gcr.io/distroless/nodejs22-debian13 

WORKDIR /app

COPY --from=build /app /app

EXPOSE 5500 

CMD ["app.js"]
