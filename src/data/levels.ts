import { Level } from '@/types/game';

export const LEVELS: Level[] = [
  {
    id: 1,
    title: 'Riscaldamento',
    deckSize: 10,
    drawnCards: [2, 5, 8, 10],
    target: 24,
    constraint: {
      id: 'no-mult',
      description: 'Vietato usare la moltiplicazione (×)',
      forbiddenOperators: ['*'],
      mustUseAllCards: false,
    },
    reward: {
      title: 'Il numero di Kaprekar (6174)',
      category: 'Matematica',
      content: 'Prendi qualsiasi numero di 4 cifre (non tutte uguali), ordinale dalla più grande alla più piccola e sottrai il numero ordinato al contrario. Ripetendo il processo, arriverai sempre a 6174 in massimo 7 passaggi!'
    }
  },
  {
    id: 2,
    title: 'Incastro Perfetto',
    deckSize: 10,
    drawnCards: [3, 4, 6, 9],
    target: 15,
    constraint: {
      id: 'all-cards',
      description: 'Devi usare TUTTE e 4 le carte pescate',
      mustUseAllCards: true,
    },
    reward: {
      title: 'La costante di Archimede',
      category: 'Storia',
      content: 'Archimede riuscì a calcolare il Pi Greco con incredibile precisione disegnando poligoni di 96 lati dentro e fuori un cerchio, senza avere calcolatrici o numeri decimali!'
    }
  },
  {
    id: 3,
    title: 'Contro il Tempo',
    deckSize: 10,
    drawnCards: [1, 7, 8, 10, 3],
    target: 53,
    constraint: {
      id: 'time-limit',
      description: 'Risolvi entro 40 secondi! Nessun operatore vietato.',
      maxTimeSeconds: 40,
    },
    reward: {
      title: 'Il paradosso del compleanno',
      category: 'Logica',
      content: 'In una classe di appena 23 ragazzi, c’è più del 50% di probabilità che due persone compiano gli anni esattamente lo stesso giorno.'
    }
  }
];
