import { Constraint } from '@/types/game';

interface ValidationResult {
  isValid: boolean;
  result?: number;
  error?: string;
}

export function evaluateExpression(
  expression: string,
  availableCards: number[],
  target: number,
  constraint: Constraint
): ValidationResult {
  if (!/^[0-9+\-*/().\s]+$/.test(expression) || expression.trim() === '') {
    return { isValid: false, error: 'Espressione non valida o vuota.' };
  }

  if (constraint.forbiddenOperators) {
    for (const op of constraint.forbiddenOperators) {
      if (expression.includes(op)) {
        return { isValid: false, error: `L'operatore "${op}" è vietato in questo livello!` };
      }
    }
  }

  const usedNumbers = expression.match(/\d+/g)?.map(Number) || [];
  const availableCopy = [...availableCards];

  for (const num of usedNumbers) {
    const index = availableCopy.indexOf(num);
    if (index === -1) {
      return { isValid: false, error: `Il numero ${num} non è tra le carte disponibili (o l'hai usato troppe volte).` };
    }
    availableCopy.splice(index, 1);
  }

  if (constraint.mustUseAllCards && availableCopy.length > 0) {
    return { isValid: false, error: 'Devi usare tutte le carte disponibili!' };
  }

  try {
    const calculated = new Function(`return (${expression})`)();

    if (typeof calculated !== 'number' || !Number.isFinite(calculated)) {
      return { isValid: false, error: 'Operazione matematica non valida (es. divisione per zero).' };
    }

    if (Math.abs(calculated - target) < 0.0001) {
      return { isValid: true, result: calculated };
    } else {
      return { isValid: false, result: calculated, error: `Il risultato è ${calculated}, ma l'obiettivo è ${target}.` };
    }
  } catch {
    return { isValid: false, error: 'Errore di sintassi nella formula (controlla le parentesi).' };
  }
}
