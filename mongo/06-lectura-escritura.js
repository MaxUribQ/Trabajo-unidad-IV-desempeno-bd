const c = db.contador_prueba;
for (let i = 0; i < 5000; i++) {
  const d = c.findOne({_id: 2});
  c.updateOne({_id: 2}, {$set: {saldo: d.saldo + 1}});
}
print("cliente terminado");