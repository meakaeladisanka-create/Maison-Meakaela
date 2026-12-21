import { createClient } from '@/lib/supabase/server';

export default async function Executive() {
  const supabase = createClient();
  const { data: tasks } = await supabase.from('tasks_computed').select('status, deadline_indicator, priority');
  const all = tasks ?? [];
  const count = (f: (t: (typeof all)[number]) => boolean) => all.filter(f).length;
  const stats = [
    { label: 'Total tasks', value: all.length },
    { label: 'Complete', value: count((t) => t.status === 'Complete') },
    { label: 'Overdue', value: count((t) => t.deadline_indicator === 'OVERDUE') },
    { label: 'Due today', value: count((t) => t.deadline_indicator === 'DUE TODAY') },
    { label: 'Next 7 days', value: count((t) => t.deadline_indicator === 'NEXT 7 DAYS') },
    { label: 'P0 open', value: count((t) => t.priority === 'P0' && t.status !== 'Complete') },
  ];
  return (
    <div>
      <p className="text-xs tracking-[.3em] uppercase text-gold">Executive Office</p>
      <h1 className="font-serif text-5xl mt-1">Good day, CEO.</h1>
      <hr className="gold-rule my-6" />
      <section aria-label="Portfolio at a glance" className="grid grid-cols-2 lg:grid-cols-3 gap-4">
        {stats.map((s) => (
          <div key={s.label} className="border border-gold/60 bg-white/40 p-5 shadow-pearl">
            <p className="text-xs tracking-widest uppercase text-espresso/80">{s.label}</p>
            <p className="font-serif text-5xl text-emerald mt-2 tabular-nums">{s.value}</p>
          </div>
        ))}
      </section>
      {all.length === 0 && (
        <p className="mt-8 border-l-2 border-gold pl-4">
          No tasks yet. Your Corporate HQ register will appear here once the Phase 1 import has been approved and run.
        </p>
      )}
    </div>
  );
}
