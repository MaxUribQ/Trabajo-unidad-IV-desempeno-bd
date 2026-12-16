print("version: " + db.version());

print("--- explain consulta por cliente ---");
printjson(db.ventas.find({idcliente:101}).explain("executionStats"));

print("--- opcounters ---");
printjson(db.serverStatus().opcounters);

print("--- connections ---");
printjson(db.serverStatus().connections);

print("--- memoria ---");
printjson(db.serverStatus().mem);

print("--- cache WiredTiger ---");
print("bytes en cache: " + db.serverStatus().wiredTiger.cache["bytes currently in the cache"]);
print("cache maxima: " + db.serverStatus().wiredTiger.cache["maximum bytes configured"]);

print("--- tamano ---");
printjson(db.stats());