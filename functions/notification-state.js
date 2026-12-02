// Shared local state for the piggybacked notification system — tracks which
// notification ids have already been shown to the user, and which ones still
// need to be acknowledged to the backend (so it can stop sending them again).
const fs = require('fs');
const os = require('os');
const path = require('path');

const appTempDir = path.join(os.homedir(), '.track360');
const statePath = path.join(appTempDir, 'notification-state.json');

function readState() {
  try {
    const state = JSON.parse(fs.readFileSync(statePath, 'utf-8'));
    return {
      lastSeenAt: state.lastSeenAt || null,
      seenIds: Array.isArray(state.seenIds) ? state.seenIds : [],
      pendingAckIds: Array.isArray(state.pendingAckIds) ? state.pendingAckIds : [],
      lastDailySummaryDate: state.lastDailySummaryDate || null,
    };
  } catch (error) {
    return { lastSeenAt: null, seenIds: [], pendingAckIds: [], lastDailySummaryDate: null };
  }
}

function writeState(state) {
  try {
    fs.mkdirSync(appTempDir, { recursive: true });
    fs.writeFileSync(statePath, JSON.stringify(state, null, 2));
  } catch (error) {
    console.error('Failed to write notification-state.json:', error.message);
  }
}

function hasSeen(id) {
  return readState().seenIds.includes(id);
}

// Called once a notification window has actually been opened for this id.
function markShown(id) {
  const state = readState();
  if (!state.seenIds.includes(id)) state.seenIds.push(id);
  if (!state.pendingAckIds.includes(id)) state.pendingAckIds.push(id);
  writeState(state);
}

// Ids shown locally but not yet confirmed-acknowledged to the backend.
function getPendingAckIds() {
  return readState().pendingAckIds;
}

// Call after the backend has successfully received the ack (piggybacked on
// the next timeline-upload request) so we stop resending it.
function clearPendingAcks(ids) {
  if (!ids || ids.length === 0) return;
  const state = readState();
  state.pendingAckIds = state.pendingAckIds.filter((id) => !ids.includes(id));
  writeState(state);
}

function touchLastSeenAt() {
  const state = readState();
  state.lastSeenAt = Date.now();
  writeState(state);
  return state;
}

function getLastDailySummaryDate() {
  return readState().lastDailySummaryDate;
}

function setLastDailySummaryDate(dateStr) {
  const state = readState();
  state.lastDailySummaryDate = dateStr;
  writeState(state);
}

module.exports = {
  readState,
  writeState,
  hasSeen,
  markShown,
  getPendingAckIds,
  clearPendingAcks,
  touchLastSeenAt,
  getLastDailySummaryDate,
  setLastDailySummaryDate,
};
