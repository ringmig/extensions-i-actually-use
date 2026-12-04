const status = document.getElementById('status');

document.getElementById('check').addEventListener('click', () => {
  chrome.runtime.sendNativeMessage('com.mediadownloader.ytdlp', { ping: true }, () => {
    const missing = /native messaging host not found/i.test(chrome.runtime.lastError?.message || '');
    status.className = missing ? 'missing' : 'ok';
    status.textContent = missing
      ? 'Not found yet. Run setup.command, then try again.'
      : 'The downloader is installed. You can close this tab.';
  });
});
