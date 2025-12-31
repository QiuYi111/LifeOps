FROM node:18-alpine
WORKDIR /app
# 这种简单逻辑不需要 package.json，直接跑单文件
COPY index.js .
# 默认开启 8080
EXPOSE 8080
CMD ["node", "index.js"]