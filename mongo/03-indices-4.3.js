function stage(p) { return p.inputStage ? p.stage + " > " + stage(p.inputStage) : p.stage; }
function resumen(titulo, cursor) {
  const e = cursor.explain("executionStats"), s = e.executionStats;
  print("--- " + titulo + " ---");
  print("plan: " + stage(e.queryPlanner.winningPlan) + " | ms: " + s.executionTimeMillis +
        " | claves: " + s.totalKeysExamined + " | docs examinados: " + s.totalDocsExamined +
        " | devueltos: " + s.nReturned);
}
const qCliente = {idcliente: 101};
const qEstFecha = {estado: "Pagada", fecha_venta: {$gte: "2025-06-01", $lt: "2025-07-01"}};

// SIN INDICES
resumen("cliente sin indice", db.ventas.find(qCliente));
resumen("estado+fecha sin indice", db.ventas.find(qEstFecha));

// CREAR INDICES
db.ventas.createIndex({idcliente: 1});
db.ventas.createIndex({estado: 1, fecha_venta: -1});

// CON INDICES
resumen("cliente con indice", db.ventas.find(qCliente));
resumen("estado+fecha con indice", db.ventas.find(qEstFecha));

// Costo de insercion: sin indices vs con 3 indices
function docs(n) {
  const est = ["Pagada", "Pendiente"], ciu = ["Culiacan", "Los Mochis", "Guasave", "Guamuchil", "Mazatlan"];
  const a = [];
  for (let i = 0; i < n; i++) a.push({
    idcliente: Math.floor(Math.random() * 2000) + 1,
    fecha_venta: "2025-06-15",
    importe: Math.round(Math.random() * 15000),
    estado: est[i % 2], ciudad: ciu[i % 5]
  });
  return a;
}
db.ventas_ins.drop(); db.ventas_ins_idx.drop();
db.ventas_ins_idx.createIndex({idcliente: 1});
db.ventas_ins_idx.createIndex({estado: 1, fecha_venta: -1});
db.ventas_ins_idx.createIndex({fecha_venta: 1});
let t = Date.now(); db.ventas_ins.insertMany(docs(50000));
print("insercion 50,000 SIN indices: " + (Date.now() - t) + " ms");
t = Date.now(); db.ventas_ins_idx.insertMany(docs(50000));
print("insercion 50,000 CON 3 indices: " + (Date.now() - t) + " ms");
db.ventas_ins.drop(); db.ventas_ins_idx.drop();

print("--- indices de ventas ---");
printjson(db.ventas.stats().indexSizes);