import GameBoard from '@/components/GameBoard';

export default function Home() {
  return (
    <main className="min-h-screen bg-slate-950 py-12 px-4">
      <div className="text-center mb-10">
        <h1 className="text-4xl font-extrabold text-white tracking-tight">
          Math<span className="text-indigo-500">Deck</span>
        </h1>
        <p className="text-slate-400 mt-2">Combina le carte, rispetta i limiti, sblocca i segreti della scienza.</p>
      </div>
      <GameBoard />
    </main>
  );
}
