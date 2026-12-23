// What the storyboard says about each kind of element and each room.
// `model` sizes the catalogue picture; `lower` and `size` frame it.
const place = 'posición, ancho, alto, movimiento y tiempo activo.', air = 'posición y ancho, altura y fuerza del aire.';
export const kinds = {
  lamp: { name: 'Lámpara', group: 'air', role: 'Levanta el avión con aire tibio constante.', how: 'Es la ayuda básica y la luz principal. La lámpara misma no rompe el avión, pero el piso sí.', change: air, model: { width: 1.6, top: 7, strength: 3 }, size: 1.3, lower: -0.4 },
  vent: { name: 'Rejilla', group: 'air', role: 'Levanta con más fuerza que una lámpara.', how: 'Una rejilla de ventilación en el piso, con aire constante y frío.', change: air, model: { width: 1.8, top: 7, strength: 3.4 }, size: 2 },
  bellows: { name: 'Fuelle', group: 'air', role: 'Sopla muy fuerte, pero solo a ratos.', how: 'Se aplasta cuando sopla. Hay que llegar a tiempo o esperar planeando.', change: 'posición, ancho, altura y fuerza del aire, y su ritmo.', model: { width: 2, top: 7, strength: 4.4 }, size: 1.7, lower: -0.3 },
  candle: { name: 'Vela', group: 'danger', role: 'Su calor levanta un poco; tocarla rompe el avión.', how: 'Es ayuda y peligro a la vez. Puede ir en el piso o sobre una mesa; el aire se mueve con ella.', change: 'posición, alto, y ancho, altura y fuerza del aire.', model: { width: 0.3, height: 1.4 }, size: 1.4 },
  table: { name: 'Mesa', group: 'danger', role: 'Obstáculo fijo: hay que pasar por encima.', how: 'Todo el bloque hasta el piso cuenta como sólido, también entre las patas.', change: place, model: { width: 2.2, height: 1.8 }, size: 2.5 },
  shelf: { name: 'Repisa', group: 'danger', role: 'Obstáculo alto: se pasa por arriba o por abajo.', how: 'Solo rompe la tabla; los libros son decoración del fondo.', change: place, model: { width: 1.8, height: 0.3 }, size: 2.2 },
  coatStand: { name: 'Perchero', group: 'danger', role: 'Obstáculo delgado y alto.', how: 'Obliga a llegar con altura entre dos corrientes de aire.', change: place, model: { width: 0.6, height: 3.5 }, size: 3.6 },
  planter: { name: 'Maceta', group: 'danger', role: 'Obstáculo de piso con hojas.', how: 'Las hojas también cuentan como sólidas. Cuanto más alta, más hojas.', change: place, model: { width: 1.6, height: 2.8 }, size: 3 },
  basket: { name: 'Cesta colgante', group: 'danger', role: 'Cuelga del techo y limita la altura.', how: 'Con una maceta debajo forma un paso estrecho.', change: place, model: { width: 1.3, height: 2 }, size: 1.7, ceiling: 1.4 },
  pendulum: { name: 'Péndulo', group: 'danger', role: 'Se balancea y cierra el paso a ratos.', how: 'Cuelga del techo. Solo rompe el disco, no la varilla.', change: place, model: { width: 0.9, height: 0.9 }, size: 1.3, ceiling: 1.1, lower: -0.3 },
  gear: { name: 'Engranaje', group: 'danger', role: 'Rueda dentada que sube y baja.', how: 'Gira siempre; el giro no cambia el golpe, que es un cuadrado.', change: place, model: { width: 1.5, height: 1.5 }, size: 1.3 },
  coil: { name: 'Bobina', group: 'danger', role: 'Base de metal de donde salta el rayo.', how: 'Rompe el avión siempre, haya rayo o no.', change: place, model: { width: 0.8, height: 2.6 }, size: 2.8 },
  arc: { name: 'Rayo', group: 'danger', role: 'Electricidad que aparece y desaparece.', how: 'Solo rompe mientras se ve. Conviene ponerlo justo encima de una bobina.', change: 'posición, alto, ancho y ritmo de encendido.', model: { width: 0.4, height: 2.2 }, size: 2.3, ceiling: 1.4 },
  moth: { name: 'Polilla de cuerda', group: 'danger', role: 'Enemigo que vuela de un lado a otro.', how: 'Repite siempre el mismo recorrido; no persigue al avión.', change: place, model: { width: 0.8, height: 0.6 }, size: 0.9 },
  dew: { name: 'Rocío', group: 'good', role: 'Suma 10 puntos si sales con él.', how: 'Cada gota pesa: el avión cae un poco más rápido, así que juntarlas es un riesgo.', change: 'posición.', model: {}, size: 0.5 },
  spark: { name: 'Chispa', group: 'good', role: 'Llave de la salida: se recoge y se lleva al instrumento.', how: 'Va sobre el avión después de tocarla. Si el avión se rompe, vuelve a su sitio.', change: 'posición; una por habitación.', model: {}, size: 0.8 },
  instrument: { name: 'Instrumento', group: 'good', role: 'Planetario que abre la salida al recibir la chispa.', how: 'Se enciende con pasar a menos de 0,9 m con la chispa. Suma 50 puntos.', change: 'posición; uno por habitación.', model: {}, size: 1.2, lower: 0.3 },
};

export const notes = {
  vestibule: {
    short: 'Aprender a subir y planear.',
    idea: 'La habitación para aprender. Las dos primeras corrientes son iguales y los peligros están quietos, así que solo hay que entender el ritmo: subir en el aire, planear y llegar a la siguiente antes de tocar el piso.',
    review: 'si es demasiado fácil o corta para empezar, y si el perchero A5 debe quedarse aquí o pasar a otra habitación.',
    roles: { A1: 'Primera subida: enseña a usar el aire.', A2: 'Segunda subida, después de la mesa.', A3: 'Última subida, más baja y angosta, antes de la salida.', A4: 'Castiga bajar demasiado en el primer planeo.', A5: 'Obliga a salir de A2 con altura.', A6: 'Enseña que arriba, en el aire, hay premio.', A7: 'Marca el planeo sobre la mesa.', A8: 'Premio por subir del todo en A2.', A9: 'Premio junto a la salida.' },
  },
  gallery: {
    short: 'Rejillas fuertes y velas.',
    idea: 'Presenta el fuego. La vela B5 está sobre una mesa, a mitad de un planeo largo: su calor ayuda, pero acercarse demasiado rompe el avión. Las repisas cierran el camino por arriba y por abajo.',
    review: 'si las velas se entienden como peligro y ayuda, y si la distancia entre B1 y B2 es justa. Aún no has aprobado las rejillas ni las velas.',
    roles: { B1: 'Subida fuerte para tomar altura antes del planeo largo.', B2: 'Segunda subida; se queda por debajo de la repisa B6.', B3: 'Impide salir bajo de B1.', B4: 'Sostiene la vela B5 y bloquea el paso bajo.', B5: 'Da un poco de altura a mitad del planeo.', B6: 'Castiga subir demasiado en B2.', B7: 'Última ayuda; hay que pasar por encima de la llama.', B8: 'Premio por subir casi hasta arriba.', B9: 'Marca el paso sobre la repisa.', B10: 'Tienta a bajar cerca de la llama.', B11: 'Premio dentro del aire de B2.' },
  },
  conservatory: {
    short: 'Llave, fuelle y puerta cerrada.',
    idea: 'La primera habitación con misión. La salida está cerrada: hay que recoger la chispa C10 y llevarla al instrumento C11. El paso entre la maceta C4 y la cesta C5 pide volar a la altura justa.',
    review: 'si se entiende sin palabras que la chispa abre la puerta. Hoy la chispa queda en el camino natural; se puede esconder más para obligar a volver.',
    roles: { C1: 'Prepara la altura para el paso estrecho.', C2: 'Subida fuerte con ritmo; la chispa está en su aire.', C3: 'Sube hasta el instrumento y la salida, que está alta.', C4: 'Parte baja del paso estrecho.', C5: 'Parte alta del paso estrecho.', C6: 'Castiga salir bajo del fuelle.', C7: 'Premio dentro del primer aire.', C8: 'Marca el centro del paso estrecho.', C9: 'Premio por subir del todo en el fuelle.' },
  },
  clockroom: {
    short: 'Peligros que se mueven.',
    idea: 'La habitación del ritmo. El péndulo y el engranaje se mueven sin parar, así que hay que mirar y elegir el momento.',
    review: 'si el movimiento se lee bien y si conviene que el péndulo y el engranaje obliguen a esperar más. Hoy, con buena altura, se pasa por encima.',
    roles: { D1: 'Altura antes del péndulo.', D2: 'Altura antes del engranaje.', D3: 'Último impulso, con ritmo.', D4: 'Barre el espacio sobre la mesa.', D5: 'Sube y baja en medio del segundo planeo.', D6: 'Cierra el paso por debajo del péndulo.', D7: 'Premio por subir en D1.', D8: 'Tienta a pasar cerca del péndulo.', D9: 'Premio por subir en D2.', D10: 'Premio dentro del aire del fuelle.' },
  },
  dynamo: {
    short: 'Electricidad y polilla.',
    idea: 'El final. Mezcla un rayo que aparece a ratos con el primer enemigo que vuela. Se pasa alto o en el momento justo.',
    review: 'si como final es bastante difícil: el piloto automático pasa por encima de todo. Aún no has aprobado la electricidad ni la polilla.',
    roles: { E1: 'Altura antes del rayo.', E2: 'Altura antes de la polilla.', E3: 'Última subida antes del final.', E4: 'Peligro fijo bajo el rayo.', E5: 'Bloquea el paso medio mientras está encendido.', E6: 'Sube y baja en medio del segundo planeo.', E7: 'Premio por subir en E1.', E8: 'Tienta a pasar cerca del rayo.', E9: 'Premio por subir en E2.', E10: 'Último premio, junto a la salida.' },
  },
};
