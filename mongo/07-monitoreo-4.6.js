const ss = db.serverStatus();
print("version: " + ss.version + " | uptime (s): " + ss.uptime);
print("conexiones actuales: " + ss.connections.current + " | disponibles: " + ss.connections.available);
print("opcounters: " + JSON.stringify(ss.opcounters));
print("memoria residente (MB): " + ss.mem.resident);
const c = ss.wiredTiger.cache;
print("cache en uso (MB): " + (c["bytes currently in the cache"] / 1048576).toFixed(1) +
      " de " + (c["maximum bytes configured"] / 1048576).toFixed(0));
const st = db.stats();
print("datos (MB): " + (st.dataSize / 1048576).toFixed(2) + " | almacenamiento (MB): " + (st.storageSize / 1048576).toFixed(2) +
      " | indices (MB): " + (st.indexSize / 1048576).toFixed(2));
print("operaciones activas: " + db.currentOp({active: true}).inprog.length);
printjson(db.ventas.aggregate([{$indexStats: {}}, {$project: {name: 1, "accesses.ops": 1}}]).toArray());