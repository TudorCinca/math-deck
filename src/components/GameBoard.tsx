'use client';

import React, { useState, useEffect } from 'react';
import { LEVELS } from '@/data/levels';
import { evaluateExpression } from '@/utils/mathEvaluator';
import { UnlockableFact } from '@/types/game';

export default function GameBoard() {
  const [currentLevelIdx, setCurrentLevelIdx] = useState(0);
  const [expression, setExpression] = useState('');
  const [feedback, setFeedback] = useState<{ type: 'error' | 'success'; msg: string } | null>(null);
  const [unlockedFacts, setUnlockedFacts] = useState<UnlockableFact[]>([]);
  const [timeLeft, setTimeLeft] = useState<number | null>(null);

  const level = LEVELS[currentLevelIdx];

  useEffect(() => {
    setExpression('');
    setFeedback(null);
    if (level.constraint.maxTimeSeconds) {
      setTimeLeft(level.constraint.maxTimeSeconds);
    } else {
      setTimeLeft(null);
    }
  }, [currentLevelIdx, level]);

  useEffect(() => {
    if (timeLeft === null || timeLeft <= 0) return;
    const timer = setInterval(() => {
      setTimeLeft((prev) => (prev && prev > 0 ? prev - 1 : 0));
    }, 1000);
    return () => clearInterval(timer);
  }, [timeLeft]);

  const handleCardClick = (num: number) => {
    setExpression((prev) => `${prev}${num}`);
  };

  const handleOperatorClick = (op: string) => {
    setExpression((prev) => `${prev} ${op} `);
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (timeLeft === 0) {
      setFeedback({ type: 'error', msg: 'Tempo scaduto! Riprova il livello.' });
      return;
    }

    const check = evaluateExpression(expression, level.drawnCards, level.target, level.constraint);
    if (check.isValid) {
      setFeedback({ type: 'success', msg: `Esatto! Hai raggiunto ${level.target}!` });
      if (!unlockedFacts.some((f) => f.title === level.reward.title)) {
        setUnlockedFacts((prev) => [...prev, level.reward]);
      }
    } else {
      setFeedback({ type: 'error', msg: check.error || 'Riprova!' });
    }
  };

  const nextLevel = () => {
    if (currentLevelIdx < LEVELS.length - 1) {
      setCurrentLevelIdx((prev) => prev + 1);
    }
  };

  return (
    <div className="max-w-2xl mx-auto p-6 bg-slate-900 text-white rounded-2xl shadow-xl border border-slate-800">
      <div className="flex justify-between items-center border-b border-slate-800 pb-4 mb-6">
        <div>
          <span className="text-xs uppercase tracking-wider text-indigo-400 font-bold">
            Livello {level.id} / {LEVELS.length}
          </span>
          <h2 className="text-2xl font-bold">{level.title}</h2>
        </div>
        <div className="text-right">
          <span className="text-sm text-slate-400">Obiettivo</span>
          <div className="text-4xl font-black text-emerald-400">{level.target}</div>
        </div>
      </div>

      <div className="bg-amber-950/40 border border-amber-500/30 rounded-xl p-4 mb-6 flex justify-between items-center">
        <div>
          <span className="text-xs font-bold uppercase text-amber-400 block">Limite attivo</span>
          <p className="text-amber-100 font-medium">{level.constraint.description}</p>
        </div>
        {timeLeft !== null && (
          <div className={`text-2xl font-mono font-bold ${timeLeft <= 10 ? 'text-red-500 animate-pulse' : 'text-amber-400'}`}>
            {timeLeft}s
          </div>
        )}
      </div>

      <div className="mb-6">
        <p className="text-sm text-slate-400 mb-3">Le tue carte (clicca per inserire):</p>
        <div className="flex gap-3 flex-wrap">
          {level.drawnCards.map((card, idx) => (
            <button
              key={idx}
              type="button"
              onClick={() => handleCardClick(card)}
              className="w-16 h-24 bg-slate-800 hover:bg-indigo-600 border-2 border-slate-600 hover:border-indigo-400 rounded-xl flex items-center justify-center text-2xl font-bold transition transform hover:-translate-y-1 shadow-md"
            >
              {card}
            </button>
          ))}
        </div>
      </div>

      <div className="flex gap-2 mb-4">
        {['+', '-', '*', '/', '(', ')'].map((op) => (
          <button
            key={op}
            type="button"
            onClick={() => handleOperatorClick(op)}
            className="px-4 py-2 bg-slate-800 hover:bg-slate-700 rounded-lg font-mono text-lg font-bold border border-slate-700"
          >
            {op === '*' ? '×' : op === '/' ? '÷' : op}
          </button>
        ))}
        <button
          type="button"
          onClick={() => setExpression('')}
          className="ml-auto px-4 py-2 bg-red-950/60 hover:bg-red-900 text-red-300 rounded-lg text-sm font-semibold border border-red-800/50"
        >
          Cancella
        </button>
      </div>

      <form onSubmit={handleSubmit} className="flex gap-3 mb-6">
        <input
          type="text"
          value={expression}
          onChange={(e) => setExpression(e.target.value)}
          placeholder="Es. (10 + 8) + 5 + 1"
          className="flex-1 bg-slate-950 border border-slate-700 rounded-xl px-4 py-3 font-mono text-lg focus:outline-none focus:border-indigo-500"
        />
        <button
          type="submit"
          className="px-6 py-3 bg-indigo-600 hover:bg-indigo-500 rounded-xl font-bold transition"
        >
          Verifica
        </button>
      </form>

      {feedback && (
        <div className={`p-4 rounded-xl mb-6 ${feedback.type === 'success' ? 'bg-emerald-950/60 border border-emerald-500/40 text-emerald-200' : 'bg-red-950/60 border border-red-500/40 text-red-200'}`}>
          <p className="font-semibold">{feedback.msg}</p>

          {feedback.type === 'success' && (
            <div className="mt-4 pt-4 border-t border-emerald-500/30">
              <span className="text-xs uppercase tracking-wider bg-emerald-500/20 text-emerald-300 px-2 py-1 rounded">
                Curiosità Sbloccata • {level.reward.category}
              </span>
              <h3 className="text-lg font-bold text-white mt-2">{level.reward.title}</h3>
              <p className="text-sm text-emerald-100/90 mt-1 leading-relaxed">{level.reward.content}</p>

              {currentLevelIdx < LEVELS.length - 1 && (
                <button
                  onClick={nextLevel}
                  className="mt-4 px-5 py-2 bg-emerald-600 hover:bg-emerald-500 text-white rounded-lg font-bold text-sm"
                >
                  Prossimo Livello →
                </button>
              )}
            </div>
          )}
        </div>
      )}

      {unlockedFacts.length > 0 && (
        <div className="border-t border-slate-800 pt-4">
          <h4 className="text-xs uppercase tracking-wider text-slate-400 font-bold mb-2">
            Taccuino delle Scoperte ({unlockedFacts.length}/{LEVELS.length})
          </h4>
          <div className="flex gap-2 flex-wrap">
            {unlockedFacts.map((fact, i) => (
              <span key={i} className="text-xs bg-slate-800 text-indigo-300 px-3 py-1 rounded-full border border-slate-700">
                🔓 {fact.title}
              </span>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}
