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
  vestibule: { short: "Frenar sobre una lámpara y volver a avanzar.", idea: "El jugador controla el avance y el aire le da altura. No hay peligros ni rocío, y los reintentos son gratis." },
  archive: { short: "Pasar sobre la mesa y por debajo de la cesta.", idea: "La mesa pide subir y la cesta da un motivo para dejar de subir. Tras dos choques se muestra el gesto de picar." },
  gallery: { short: "Aprovechar el calor sin tocar la llama.", idea: "La llama rompe el avión, pero su calor da la altura que hace falta para pasar el perchero." },
  greenhouse: { short: "Reconocer, recoger y entregar la chispa.", idea: "Hay que recoger la estrella y llevarla al planetario, que abre la puerta. Una flecha guía hacia el paso que falta." },
  bellows: { short: "Esperar el soplo antes de cruzar.", idea: "El primer fuelle enseña a esperar y el segundo prueba si se reconoce el mismo ritmo." },
  clockroom: { short: "Anticipar dónde estará la rueda.", idea: "El hueco entre la rueda y la cesta se abre y se cierra. Se observa desde la lámpara F4 antes de salir." },
  moth: { short: "Elegir entre dos alturas en movimiento.", idea: "Se puede conservar la altura o picar por una gota bajo la segunda polilla." },
  dynamo: { short: "Leer la pausa entre descargas.", idea: "Los rayos cubren toda la altura. Hay que cruzar cuando se apagan." },
  dome: { short: "Recuperar el control entre dos peligros.", idea: "Un vuelo largo dividido en decisiones cortas: recoger la chispa, cruzar el rayo, pasar la rueda y entregar la chispa." },
};
