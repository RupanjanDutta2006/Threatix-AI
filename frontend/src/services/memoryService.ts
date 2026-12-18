import api from './api';
import {
  MemoryBriefingResponse,
  MemoryStatusResponse,
  SaveMemoryPayload,
  SecurityMemoryEntry,
} from '../types/memory';

/**
 * Geniffy-ready frontend memory service.
 *
 * All Geniffy SDK calls and API key handling live strictly on the backend.
 * When backend memory endpoints (/api/v1/memory/*) are enabled, these helpers
 * connect directly without exposing credentials to the browser.
 */

export const getMemoryStatus = async (): Promise<MemoryStatusResponse> => {
  try {
    const response = await api.get<MemoryStatusResponse>('/memory/status');
    return response.data;
  } catch {
    return {
      available: false,
      provider: 'geniffy',
      space_prefix: 'user_',
      message:
        'Backend Geniffy memory endpoints are not enabled yet. Showing verified scan history from the backend database.',
    };
  }
};

export const getMemoryBriefing = async (
  userId: string,
  cue?: string
): Promise<MemoryBriefingResponse> => {
  const response = await api.get<MemoryBriefingResponse>('/memory/briefing', {
    params: { user_id: userId, cue },
  });
  return response.data;
};

export const saveSecurityMemory = async (
  payload: SaveMemoryPayload
): Promise<SecurityMemoryEntry> => {
  const response = await api.post<SecurityMemoryEntry>('/memory/entries', payload);
  return response.data;
};

export const forgetUserMemory = async (userId: string): Promise<void> => {
  await api.delete(`/memory/spaces/${encodeURIComponent(userId)}`);
};
