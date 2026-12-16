function resumen(titulo, cursor) {
  const e = cursor.explain("executionStats");
  const s = e.executionStats;
  print("--- " + titulo + " ---");
  print("etapa: " + (e.queryPlanner.winningPlan.stage || e.queryPlanner.winningPlan.inputStage.stage));
  print("tiempo ms: " + s.executionTimeMillis);
  print("docs examinados: " + s.totalDocsExamined);
  print("docs devueltos: " + s.nReturned);
}

//sin la proyeccion
resumen("antes: sin proyeccion", db.ventas.find({fecha_venta: {$gte: "2025-06-01", $lt: "2025-07-01"}}));

//con proyeccion
resumen("despues: con proyeccion", db.ventas.find(
  {fecha_venta: {$gte: "2025-06-01", $lt: "2025-07-01"}},
  {idcliente: 1, importe: 1, _id: 0}
));

print("--- estadisticas de coleccion ---");
const st = db.runCommand({collStats: "ventas"});
print("documentos: " + st.count + " | tamano: " + st.size + " | indices: " + st.nindexes);