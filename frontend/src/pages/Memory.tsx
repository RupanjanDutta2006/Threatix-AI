import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  Brain,
  Search,
  RefreshCw,
  ArrowRight,
  Trash2,
  Plus,
  CheckCircle2,
  Clock,
  AlertTriangle,
} from 'lucide-react';
import { getScans } from '../services/api';
import {
  forgetUserMemory,
  getMemoryBriefing,
  getMemoryStatus,
  saveSecurityMemory,
} from '../services/memoryService';
import { ScanListItem } from '../types';
import { MemoryBriefingResponse, MemoryStatusResponse } from '../types/memory';
import { RiskBadge } from '../components/RiskBadge';

export const Memory: React.FC = () => {
  const [memoryStatus, setMemoryStatus] = useState<MemoryStatusResponse | null>(null);
  const [briefing, setBriefing] = useState<MemoryBriefingResponse | null>(null);
  const [scans, setScans] = useState<ScanListItem[]>([]);
  const [searchQuery, setSearchQuery] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  // Essential memory controls (only shown when backend memory API is available)
  const [noteTarget, setNoteTarget] = useState('');
  const [noteSummary, setNoteSummary] = useState('');
  const [savingNote, setSavingNote] = useState(false);
  const [actionMessage, setActionMessage] = useState<string | null>(null);

  const loadData = async () => {
    setLoading(true);
    setError(null);
    try {
      const [statusRes, scansRes] = await Promise.all([
        getMemoryStatus(),
        getScans({ query: searchQuery.trim() || undefined, limit: 25 }),
      ]);
      setMemoryStatus(statusRes);
      setScans(scansRes.items);

      if (statusRes.available) {
        const briefingRes = await getMemoryBriefing('default', searchQuery.trim() || undefined);
        setBriefing(briefingRes);
      } else {
        setBriefing(null);
      }
    } catch (err: any) {
      setError(err?.response?.data?.detail || 'Failed to load remembered security history.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadData();
  }, []);

  const handleSearch = (e: React.FormEvent) => {
    e.preventDefault();
    loadData();
  };

  const handleSaveNote = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!noteTarget.trim() || !noteSummary.trim()) return;
    setSavingNote(true);
    setActionMessage(null);
    setError(null);
    try {
      await saveSecurityMemory({
        user_id: 'default',
        kind: 'note',
        target: noteTarget.trim(),
        summary: noteSummary.trim(),
      });
      setNoteTarget('');
      setNoteSummary('');
      setActionMessage('Security decision saved to memory.');
      await loadData();
    } catch (err: any) {
      setError(err?.response?.data?.detail || 'Failed to save memory entry.');
    } finally {
      setSavingNote(false);
    }
  };

  const handleForgetMemory = async () => {
    setError(null);
    setActionMessage(null);
    try {
      await forgetUserMemory('default');
      setActionMessage('User memory space cleared.');
      await loadData();
    } catch (err: any) {
      setError(err?.response?.data?.detail || 'Failed to clear memory space.');
    }
  };

  return (
    <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 py-8 space-y-6 font-sans">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-[#ff5500]/15 text-[#ff5500] border border-[#ff5500]/30 text-xs font-bold uppercase tracking-wider mb-2 font-mono">
            <Brain size={14} /> Security Memory
          </div>
          <h1 className="text-2xl sm:text-3xl font-extrabold text-[#141416]">
            Remembered History &amp; Decisions
          </h1>
          <p className="text-sm text-[#52504c] mt-1 font-medium">
            Review past scan verdicts and user security decisions in one place.
          </p>
        </div>

        <button
          type="button"
          onClick={loadData}
          disabled={loading}
          className="self-start sm:self-auto px-4 py-2.5 rounded-xl bg-white border border-[#dedad2] hover:bg-[#f7f5f0] text-xs font-bold text-[#141416] flex items-center gap-2 transition-all shadow-sm cursor-pointer"
        >
          <RefreshCw size={14} className={loading ? 'animate-spin' : ''} />
          Refresh
        </button>
      </div>

      {/* Geniffy Integration Status Card */}
      <div className="bg-white border border-[#dedad2] rounded-2xl p-5 shadow-sm flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div className="flex items-start gap-3">
          <div
            className={`p-2 rounded-xl border shrink-0 ${
              memoryStatus?.available
                ? 'bg-emerald-50 text-emerald-700 border-emerald-200'
                : 'bg-[#f7f5f0] text-[#52504c] border-[#dedad2]'
            }`}
          >
            {memoryStatus?.available ? <CheckCircle2 size={18} /> : <Clock size={18} />}
          </div>
          <div>
            <div className="text-xs font-bold text-[#141416] font-mono uppercase tracking-wider">
              Long-Term Memory (Geniffy-Ready)
            </div>
            <p className="text-xs text-[#52504c] mt-1 font-medium">
              {memoryStatus?.message ||
                'Checking backend memory availability...'}
            </p>
          </div>
        </div>

        <span
          className={`self-start sm:self-auto text-[11px] font-mono font-bold px-3 py-1 rounded-full border shrink-0 ${
            memoryStatus?.available
              ? 'bg-emerald-50 text-emerald-800 border-emerald-200'
              : 'bg-[#f7f5f0] text-[#52504c] border-[#dedad2]'
          }`}
        >
          {memoryStatus?.available ? 'Connected (Backend)' : 'Awaiting Backend Setup'}
        </span>
      </div>

      {actionMessage && (
        <div className="p-3.5 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-800 text-xs font-medium">
          {actionMessage}
        </div>
      )}

      {error && (
        <div className="p-3.5 rounded-xl bg-red-50 border border-red-200 text-red-700 text-xs font-medium flex items-center gap-2">
          <AlertTriangle size={15} className="shrink-0" />
          <span>{error}</span>
        </div>
      )}

      {/* Essential Memory Controls — rendered ONLY when backend Geniffy functionality is active */}
      {memoryStatus?.available && (
        <div className="bg-white border border-[#dedad2] rounded-2xl p-5 shadow-sm space-y-4">
          <div className="flex items-center justify-between">
            <h2 className="text-xs font-bold text-[#141416] uppercase tracking-wider font-mono">
              User Memory Controls
            </h2>
            <button
              type="button"
              onClick={handleForgetMemory}
              className="px-3 py-1.5 rounded-lg bg-red-50 hover:bg-red-600 text-red-700 hover:text-white border border-red-200 text-xs font-bold flex items-center gap-1.5 transition-colors cursor-pointer"
            >
              <Trash2 size={13} /> Forget My Memory
            </button>
          </div>

          {briefing && (
            <div className="p-3.5 rounded-xl bg-[#f7f5f0] border border-[#dedad2] text-xs text-[#141416]">
              <span className="font-bold font-mono block mb-1">Remembered Context:</span>
              <p className="text-[#52504c]">
                {briefing.known ? briefing.briefing : 'Nothing is remembered about this user yet.'}
              </p>
            </div>
          )}

          <form onSubmit={handleSaveNote} className="grid grid-cols-1 sm:grid-cols-3 gap-3">
            <input
              type="text"
              value={noteTarget}
              onChange={(e) => setNoteTarget(e.target.value)}
              placeholder="Domain or URL (e.g. example.com)"
              className="px-3.5 py-2.5 bg-[#f7f5f0] border border-[#dedad2] rounded-xl text-xs text-[#141416] focus:outline-none focus:bg-white focus:border-[#ff5500] font-mono"
            />
            <input
              type="text"
              value={noteSummary}
              onChange={(e) => setNoteSummary(e.target.value)}
              placeholder="Decision or note (e.g. Verified corporate portal)"
              className="px-3.5 py-2.5 bg-[#f7f5f0] border border-[#dedad2] rounded-xl text-xs text-[#141416] focus:outline-none focus:bg-white focus:border-[#ff5500]"
            />
            <button
              type="submit"
              disabled={savingNote || !noteTarget.trim() || !noteSummary.trim()}
              className="px-4 py-2.5 rounded-xl bg-[#141416] hover:bg-[#ff5500] disabled:bg-[#dedad2] text-white text-xs font-bold flex items-center justify-center gap-1.5 transition-colors cursor-pointer"
            >
              <Plus size={14} /> {savingNote ? 'Saving...' : 'Save Decision'}
            </button>
          </form>
        </div>
      )}

      {/* Search + Remembered Scan History */}
      <div className="bg-white border border-[#dedad2] rounded-2xl p-5 shadow-sm space-y-4">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
          <h2 className="text-sm font-bold text-[#141416] uppercase tracking-wider font-mono">
            Remembered Scan Verdicts ({scans.length})
          </h2>

          <form onSubmit={handleSearch} className="relative w-full sm:w-80">
            <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 text-[#787570] w-4 h-4" />
            <input
              type="text"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder="Filter remembered URLs or messages..."
              className="w-full pl-10 pr-4 py-2 bg-[#f7f5f0] border border-[#dedad2] rounded-xl text-xs text-[#141416] placeholder-[#787570] focus:outline-none focus:bg-white focus:border-[#ff5500] font-mono"
            />
          </form>
        </div>

        {loading ? (
          <div className="py-12 text-center text-xs text-[#52504c] space-y-2">
            <div className="w-6 h-6 border-2 border-[#ff5500] border-t-transparent rounded-full animate-spin mx-auto" />
            <p>Loading remembered history...</p>
          </div>
        ) : scans.length > 0 ? (
          <div className="divide-y divide-[#dedad2]/70">
            {scans.map((scan) => (
              <div
                key={scan.id}
                className="py-3.5 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
              >
                <div className="flex items-center gap-3 min-w-0">
                  <RiskBadge level={scan.risk_level} size="sm" />
                  <span className="text-[10px] font-bold uppercase px-2 py-0.5 rounded bg-[#f7f5f0] text-[#141416] border border-[#dedad2] font-mono shrink-0">
                    {scan.scan_type}
                  </span>
                  <span className="text-xs font-semibold text-[#141416] truncate font-mono">
                    {scan.target}
                  </span>
                </div>

                <div className="flex items-center gap-4 shrink-0 text-xs">
                  <span className="text-[#52504c] font-mono">
                    Score: <strong className="text-[#141416]">{scan.risk_score}/100</strong>
                  </span>
                  <span className="text-[#52504c] hidden md:inline">
                    {new Date(scan.created_at).toLocaleDateString()}
                  </span>
                  <Link
                    to={`/report/${scan.id}`}
                    className="text-[#ff5500] hover:text-[#e04b00] font-bold inline-flex items-center gap-1"
                  >
                    Dossier <ArrowRight size={12} />
                  </Link>
                </div>
              </div>
            ))}
          </div>
        ) : (
          <div className="py-12 text-center text-xs text-[#52504c] space-y-2">
            <p className="font-semibold text-[#141416]">No remembered security scans yet.</p>
            <Link
              to="/scanner"
              className="inline-flex items-center gap-1 text-[#ff5500] font-bold hover:underline"
            >
              Scan a URL or message <ArrowRight size={12} />
            </Link>
          </div>
        )}
      </div>
    </div>
  );
};

export default Memory;
