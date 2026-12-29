export type Operator = '+' | '-' | '*' | '/';

export interface Constraint {
  id: string;
  description: string;
  forbiddenOperators?: Operator[];
  mustUseAllCards?: boolean;
  maxTimeSeconds?: number;
}

export interface UnlockableFact {
  title: string;
  category: 'Matematica' | 'Scienza' | 'Storia' | 'Logica';
  content: string;
}

export interface Level {
  id: number;
  title: string;
  deckSize: number;
  drawnCards: number[];
  target: number;
  constraint: Constraint;
  reward: UnlockableFact;
}
