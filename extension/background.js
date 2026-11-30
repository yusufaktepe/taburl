const host = "com.taburl";
const port = chrome.runtime.connectNative(host);

function sendActiveTabUrl() {
  chrome.tabs.query(
    { active: true, lastFocusedWindow: true },
    ([tab]) => {
      if (tab?.url)
        port.postMessage({ url: tab.url });
    }
  );
}

chrome.tabs.onActivated.addListener(sendActiveTabUrl);

chrome.tabs.onUpdated.addListener((tabId, changeInfo, tab) => {
  if (tab.active && changeInfo.url)
    sendActiveTabUrl();
});

chrome.windows.onFocusChanged.addListener((windowId) => {
  if (windowId !== chrome.windows.WINDOW_ID_NONE)
    sendActiveTabUrl();
});

sendActiveTabUrl();
