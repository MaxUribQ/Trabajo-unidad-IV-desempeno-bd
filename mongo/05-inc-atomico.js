const c = db.contador_prueba;
for (let i = 0; i < 5000; i++) c.updateOne({_id: 1}, {$inc: {saldo: 1}});
print("cliente terminado");