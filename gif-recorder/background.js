/**
 * GIF Recorder - Background Service Worker
 * Uses tabCapture for continuous stream (no rate limit).
 */

let isRecording = false;

// ── Context Menu ──

chrome.runtime.onInstalled.addListener(() => {
  chrome.contextMenus.create({
    id: 'gif-recorder',
    title: 'Record Area as GIF',
    contexts: ['all'] // fullscreen targets are usually video/canvas/image, not 'page'
  });
});

chrome.contextMenus.onClicked.addListener(async (info, tab) => {
  if (info.menuItemId !== 'gif-recorder') return;

  if (isRecording) {
    stopRecording(tab.id);
    return;
  }

  // No "busy" gate here: content.js guards against double injection itself,
  // and a stale gate (tab reloaded mid-selection) used to swallow every later click.
  try {
    // injectImmediately: by default Chrome holds the injection until the page has finished
    // loading, which on heavy or still-streaming pages delayed the overlay by many seconds
    await chrome.scripting.executeScript({ target: { tabId: tab.id }, files: ['lib/gifenc.js'], injectImmediately: true });
    await chrome.scripting.executeScript({ target: { tabId: tab.id }, files: ['content.js'], injectImmediately: true });
  } catch (err) {
    // Pages Chrome forbids (chrome://, Web Store, other extensions' pages) end here
    console.error('Inject failed:', err);
    chrome.action.setBadgeText({ text: 'N/A', tabId: tab.id });
    chrome.action.setBadgeBackgroundColor({ color: '#888', tabId: tab.id });
    setTimeout(() => chrome.action.setBadgeText({ text: '', tabId: tab.id }), 3000);
  }
});

// ── Extension icon click = stop ──

chrome.action.onClicked.addListener((tab) => {
  if (isRecording) stopRecording(tab.id);
});

// ── Messages ──

chrome.runtime.onMessage.addListener((msg, sender, sendResponse) => {
  const tabId = sender.tab?.id;

  if (msg.type === 'request-stream') {
    isRecording = true;
    chrome.action.setBadgeText({ text: 'REC' });
    chrome.action.setBadgeBackgroundColor({ color: '#ff0000' });
    chrome.contextMenus.update('gif-recorder', { title: 'Stop GIF Recording' });

    chrome.tabCapture.getMediaStreamId({ targetTabId: tabId, consumerTabId: tabId }, (streamId) => {
      if (chrome.runtime.lastError) {
        console.error('tabCapture error:', chrome.runtime.lastError.message);
        sendResponse({ error: chrome.runtime.lastError.message });
      } else {
        sendResponse({ streamId });
      }
    });
    return true; // async response
  }

  if (msg.type === 'stop-recording') {
    stopRecording(tabId);
  }

  if (msg.type === 'download-gif') {
    chrome.downloads.download({
      url: msg.dataUrl,
      filename: msg.filename || 'recording.gif',
      saveAs: false
    });
  }
});

function stopRecording(tabId) {
  if (!isRecording) return;
  isRecording = false;
  chrome.action.setBadgeText({ text: '' });
  chrome.contextMenus.update('gif-recorder', { title: 'Record Area as GIF' });
  if (tabId) chrome.tabs.sendMessage(tabId, { type: 'stop-recording' });
}
