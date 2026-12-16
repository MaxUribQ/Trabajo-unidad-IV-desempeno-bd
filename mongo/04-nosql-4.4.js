function stage(p) { return p.inputStage ? p.stage + " > " + stage(p.inputStage) : p.stage; }
function datos(titulo, e) {
  const c = e.stages ? e.stages[0].$cursor : e;
  const s = c.executionStats;
  print("--- " + titulo + " ---");
  print("plan: " + stage(c.queryPlanner.winningPlan) + " | ms: " + s.executionTimeMillis +
        " | claves: " + s.totalKeysExamined + " | docs examinados: " + s.totalDocsExamined +
        " | devueltos: " + s.nReturned);
}
function medir(titulo, fn, veces) {
  fn(); // calentamiento
  const t = Date.now();
  for (let i = 0; i < veces; i++) fn();
  print(titulo + ": " + ((Date.now() - t) / veces).toFixed(1) + " ms promedio (" + veces + " corridas)");
}

print("===== A. INDICE COMPUESTO: filtro + orden =====");
const q = () => db.ventas.find({estado: "Pagada"}).sort({fecha_venta: -1});
datos("sin indice (hint $natural)", q().hint({$natural: 1}).explain("executionStats"));
datos("con indice (estado, fecha_venta)", q().explain("executionStats"));

print("===== B. AGREGACION: top 10 clientes por ventas pagadas =====");
const pipe = [
  {$match: {estado: "Pagada"}},
  {$group: {_id: "$idcliente", totalVentas: {$sum: "$importe"}, operaciones: {$sum: 1}}},
  {$sort: {totalVentas: -1}},
  {$limit: 10}
];
datos("pipeline ($match usa el indice)", db.ventas.explain("executionStats").aggregate(pipe));
printjson(db.ventas.aggregate(pipe).toArray());

print("===== C. DISENO: referenciado vs desnormalizado =====");
db.clientes.drop();
void db.clientes.insertMany(db.ventas.distinct("idcliente").map(id =>
  ({_id: id, nombre: "Cliente " + id, correo: "cliente" + id + "@correo.com"})));
db.ventas_desnorm.drop();
db.ventas.aggregate([
  {$lookup: {from: "clientes", localField: "idcliente", foreignField: "_id", as: "cliente"}},
  {$unwind: "$cliente"},
  {$project: {idcliente: 1, fecha_venta: 1, importe: 1, estado: 1, ciudad: 1,
              cliente: {nombre: "$cliente.nombre", correo: "$cliente.correo"}}},
  {$out: "ventas_desnorm"}
]);
print("clientes: " + db.clientes.countDocuments() + " | ventas_desnorm: " + db.ventas_desnorm.countDocuments());
print("documento referenciado:");   printjson(db.ventas.findOne({idcliente: 101}));
print("documento desnormalizado:"); printjson(db.ventas_desnorm.findOne({idcliente: 101}));

const refPipe = [
  {$match: {estado: "Pagada"}},
  {$group: {_id: "$idcliente", total: {$sum: "$importe"}}},
  {$sort: {total: -1}}, {$limit: 10},
  {$lookup: {from: "clientes", localField: "_id", foreignField: "_id", as: "c"}},
  {$project: {total: 1, nombre: {$first: "$c.nombre"}}}
];
const desPipe = [
  {$match: {estado: "Pagada"}},
  {$group: {_id: {id: "$idcliente", nombre: "$cliente.nombre"}, total: {$sum: "$importe"}}},
  {$sort: {total: -1}}, {$limit: 10}
];
medir("lectura referenciada ($lookup)", () => db.ventas.aggregate(refPipe).toArray(), 5);
medir("lectura desnormalizada", () => db.ventas_desnorm.aggregate(desPipe).toArray(), 5);

let t = Date.now();
let r = db.clientes.updateOne({_id: 101}, {$set: {nombre: "Cliente 101 (editado)"}});
print("actualizar nombre REFERENCIADO: " + r.modifiedCount + " documento(s), " + (Date.now() - t) + " ms");
t = Date.now();
r = db.ventas_desnorm.updateMany({idcliente: 101}, {$set: {"cliente.nombre": "Cliente 101 (editado)"}});
print("actualizar nombre DESNORMALIZADO: " + r.modifiedCount + " documento(s), " + (Date.now() - t) + " ms");

const a = db.runCommand({collStats: "ventas"}), b = db.runCommand({collStats: "ventas_desnorm"});
print("tamano datos ventas: " + a.size + " bytes | ventas_desnorm: " + b.size + " bytes");