#!/bin/bash

###
# Инициализируем configsvr
###

echo "=== Инициализация config_server ==="
docker compose exec -T configSrv mongosh --port 27019 --quiet <<EOF
rs.initiate(
  {
    _id : "config_server",
       configsvr: true,
    members: [
      { _id : 0, host : "configSrv:27019" }
    ]
  }
);
print("config_server инициализирован.");
EOF

###
# Инициализируем шарды
###

echo "=== Инициализация shard1 ==="
docker compose exec -T shard1 mongosh --port 27018 --quiet <<EOF
rs.initiate(
  {
    _id : "shard1",
    members: [
      { _id : 0, host : "shard1:27018" },
    ]
  }
);
print("shard1 инициализирован.");
EOF

echo "=== Инициализация shard2 ==="
docker compose exec -T shard2 mongosh --port 27020 --quiet <<EOF
rs.initiate(
  {
    _id : "shard2",
    members: [
      { _id : 0, host : "shard2:27020" },
    ]
  }
);
print("shard2 инициализирован.");
EOF

###
# Инициализируем роутер
###

sleep 5

echo "=== Подключение к mongos и добавление шардов ==="
docker compose exec -T mongos_router mongosh --port 27017 <<EOF
sh.addShard("shard1/shard1:27018");
sh.addShard("shard2/shard2:27020");

sh.enableSharding("somedb");
sh.shardCollection("somedb.helloDoc", { "name" : "hashed" } )

use somedb
for(var i = 0; i < 1000; i++) db.helloDoc.insertOne({age:i, name:"ly"+i})
print("Всего документов в somedb.helloDoc: " + db.helloDoc.countDocuments());
EOF

echo "=== Проверка распределения данных по шардам ==="
docker compose exec -T shard1 mongosh --port 27018 --quiet <<EOF
use somedb;
print("Документов на shard1: " + db.helloDoc.countDocuments());
EOF

docker compose exec -T shard2 mongosh --port 27020 --quiet <<EOF
use somedb;
print("Документов на shard2: " + db.helloDoc.countDocuments());
EOF

sleep 10