const apiBase = '/api/v1';
const statusEl = document.getElementById('status');
const messageEl = document.getElementById('message');
const loginCard = document.getElementById('login-card');
const profileCard = document.getElementById('profile-card');
const tasksCard = document.getElementById('tasks-card');
const historyCard = document.getElementById('history-card');
const tasksList = document.getElementById('tasks-list');
const historyList = document.getElementById('history-list');

const userIdInput = document.getElementById('user-id');
const referrerCodeInput = document.getElementById('referrer-code');
const copyCodeButton = document.getElementById('copy-code');
const copyInviteCodeButton = document.getElementById('copy-invite-code');
const loadProfileButton = document.getElementById('load-profile');
const registerButton = document.getElementById('register-user');
const refreshButton = document.getElementById('refresh-profile');
const profileLanguageSelect = document.getElementById('profile-language');
const installButton = document.getElementById('install-app');
const downloadUrl = document.getElementById('download-url');
const statsCard = document.getElementById('stats-card');
const statsToday = document.getElementById('stats-today');
const statsWeek = document.getElementById('stats-week');
const statsMonth = document.getElementById('stats-month');
const statsHighest = document.getElementById('stats-highest');
const inviteCodeText = document.getElementById('invite-code-text');
const rewardsList = document.getElementById('rewards-list');
const profileNameDisplay = document.getElementById('profile-name-display');
const navButtons = document.querySelectorAll('.nav-button');
const pagePanels = document.querySelectorAll('.page-panel');
const welcomeCard = document.getElementById('welcome-card');

let currentUserId = null;
let currentBalance = 0;
let deferredPrompt = null;

navButtons.forEach((button) => {
  button.addEventListener('click', () => {
    showPage(button.dataset.page);
  });
});

const startButton = document.getElementById('get-started');
if (startButton) {
  startButton.addEventListener('click', () => {
    showPage('dashboard');
  });
}

let messageTimeout = null;
function showMessage(text, type = 'info') {
  messageEl.textContent = text;
  messageEl.classList.remove('error', 'success', 'hidden');
  if (type === 'error') {
    messageEl.classList.add('error');
  } else if (type === 'success') {
    messageEl.classList.add('success');
  }
  if (!text) {
    messageEl.classList.add('hidden');
    return;
  }
  clearTimeout(messageTimeout);
  messageTimeout = setTimeout(() => {
    messageEl.classList.add('hidden');
  }, 4500);
}

window.addEventListener('beforeinstallprompt', (event) => {
  event.preventDefault();
  deferredPrompt = event;
  if (installButton) {
    installButton.classList.remove('hidden');
  }
});

if (installButton) {
  installButton.addEventListener('click', async () => {
    if (!deferredPrompt) {
      showMessage('نصب اپ در این مرورگر پشتیبانی نمی‌شود.', 'error');
      return;
    }
    deferredPrompt.prompt();
    const choice = await deferredPrompt.userChoice;
    if (choice.outcome === 'accepted') {
      showMessage('اپلیکیشن نصب شد. از آن لذت ببرید!');
    } else {
      showMessage('نصب اپ لغو شد.');
    }
    deferredPrompt = null;
    installButton.classList.add('hidden');
  });
}

function setStatus(text) {
  if (statusEl) {
    statusEl.textContent = text;
  }
}

function updateOnlineStatus() {
  const message = navigator.onLine ? 'اتصال اینترنت برقرار است.' : 'آفلاین: اتصال اینترنت قطع است.';
  setStatus(message);
}

function setUserId(userId) {
  currentUserId = userId;
  localStorage.setItem('smr_user_id', String(userId));
  userIdInput.value = String(userId);
}

function showPage(page) {
  showMessage('');
  pagePanels.forEach((panel) => {
    const pages = panel.dataset.page.split(' ');
    panel.classList.toggle('hidden', !pages.includes(page));
  });
  if (welcomeCard) {
    welcomeCard.classList.toggle('hidden', page !== 'welcome');
  }
  if (loginCard) {
    loginCard.classList.toggle('hidden', page !== 'welcome');
  }
  navButtons.forEach((button) => {
    button.classList.toggle('active', button.dataset.page === page);
  });
  if (page === 'gifts' && currentUserId) {
    loadRewards(currentUserId);
  }
}

async function request(path, options = {}) {
  const response = await fetch(path, options);
  const text = await response.text();
  try {
    const data = JSON.parse(text);
    if (!response.ok) {
      throw new Error(data.detail || data.message || 'خطا در ارتباط با سرور');
    }
    return data;
  } catch (error) {
    if (response.ok) {
      return text;
    }
    throw error;
  }
}

async function registerUser(userId) {
  setStatus('در حال ثبت‌نام...');
  try {
    const referrer = referrerCodeInput.value.trim();
    const displayName = document.getElementById('profile-name').value.trim();
    const language = profileLanguageSelect?.value || 'FA';
    const registerUrl = `${apiBase}/users/${userId}/register`;
    await request(registerUrl, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        referrer_code: referrer || undefined,
        display_name: displayName || undefined,
        language: language || undefined,
      }),
    });
    setUserId(userId);
    showMessage('ثبت‌نام با موفقیت انجام شد. اکنون می‌توانید پروفایل را بارگذاری کنید.');
    await loadProfile(userId);
  } catch (error) {
    showMessage(error.message, 'error');
    setStatus('خطا در ثبت‌نام');
  }
}

async function loadProfile(userId) {
  setStatus('در حال دریافت پروفایل...');
  try {
    const profile = await request(`${apiBase}/users/${userId}/profile`);
    setUserId(userId);
    currentBalance = profile.balance;
    document.getElementById('profile-code').textContent = profile.code;
    document.getElementById('profile-balance').textContent = `${profile.balance} SMR`;
    document.getElementById('profile-referrals').textContent = profile.referrals;
    document.getElementById('profile-language').textContent = profile.language;
    document.getElementById('profile-referred').textContent = profile.referred_by || 'ندارد';
    if (profileNameDisplay) {
      profileNameDisplay.textContent = profile.display_name || 'ندارد';
    }
    const profileNameInput = document.getElementById('profile-name');
    if (profileNameInput) {
      profileNameInput.value = profile.display_name || '';
    }
    if (profileLanguageSelect) {
      profileLanguageSelect.value = profile.language || 'FA';
    }
    inviteCodeText.textContent = profile.code;
    profileCard.classList.remove('hidden');
    statsCard.classList.remove('hidden');
    tasksCard.classList.remove('hidden');
    historyCard.classList.remove('hidden');
    showPage('dashboard');
    showMessage('پروفایل بارگذاری شد.');
    setStatus('کاربر وارد شده');
    await loadStats(userId);
    await loadTasks(userId);
    await loadHistory(userId);
    await loadRewards(userId);
  } catch (error) {
    if (error.message.includes('User not found')) {
      showMessage('کاربر پیدا نشد. برای ثبت‌نام روی دکمه ثبت‌نام بزنید.', 'error');
      profileCard.classList.add('hidden');
      statsCard.classList.add('hidden');
      tasksCard.classList.add('hidden');
      historyCard.classList.add('hidden');
      setStatus('کاربر ثبت‌نام نشده');
    } else {
      showMessage(error.message, 'error');
      setStatus('خطا در بارگذاری');
    }
  }
}

async function loadTasks(userId) {
  tasksList.textContent = 'در حال بارگذاری وظایف...';
  try {
    const tasks = await request(`${apiBase}/users/${userId}/tasks`);
    if (!tasks || tasks.length === 0) {
      tasksList.textContent = 'هیچ وظیفه‌ای یافت نشد.';
      return;
    }

    tasksList.innerHTML = '';
    tasks.forEach((task) => {
      const card = document.createElement('div');
      card.className = 'task-item';

      const title = document.createElement('h3');
      title.textContent = `${task.icon} ${task.label}`;
      card.appendChild(title);

      const statusRow = document.createElement('div');
      statusRow.className = 'task-status';
      const statuses = [
        { text: task.active ? 'فعال' : 'غیرفعال', className: task.active ? 'active' : '' },
        { text: task.opened ? 'باز شده' : 'باز نشده', className: task.opened ? 'opened' : '' },
        { text: task.completed ? 'تکمیل شده' : 'در انتظار', className: task.completed ? 'completed' : '' },
      ];
      statuses.forEach((status) => {
        const badge = document.createElement('span');
        badge.textContent = status.text;
        if (status.className) {
          badge.classList.add(status.className);
        }
        statusRow.appendChild(badge);
      });
      card.appendChild(statusRow);

      if (task.link) {
        const link = document.createElement('a');
        link.href = task.link;
        link.textContent = 'باز کردن لینک وظیفه';
        link.target = '_blank';
        link.rel = 'noreferrer noopener';
        card.appendChild(link);
      }

      const buttonRow = document.createElement('div');
      buttonRow.className = 'task-buttons';

      const openButton = document.createElement('button');
      openButton.textContent = 'علامت زدن باز شده';
      openButton.disabled = !task.active || !task.link;
      openButton.onclick = async () => {
        try {
          await request(`${apiBase}/users/${userId}/tasks/open`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ platform: task.platform }),
          });
          showMessage('وضعیت باز شدن لینک ثبت شد.');
          await loadTasks(userId);
        } catch (error) {
          showMessage(error.message, 'error');
        }
      };
      buttonRow.appendChild(openButton);

      const completeButton = document.createElement('button');
      completeButton.textContent = 'تکمیل وظیفه';
      completeButton.disabled = !task.active || task.completed || !task.link;
      completeButton.onclick = async () => {
        try {
          const result = await request(`${apiBase}/users/${userId}/tasks/complete`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ platform: task.platform }),
          });
          if (result.success) {
            showMessage('وظیفه با موفقیت ثبت شد.');
            await loadProfile(userId);
            await loadTasks(userId);
          }
        } catch (error) {
          showMessage(error.message, 'error');
        }
      };
      buttonRow.appendChild(completeButton);
      card.appendChild(buttonRow);
      tasksList.appendChild(card);
    });
  } catch (error) {
    tasksList.textContent = 'خطا در دریافت وظایف.';
    showMessage(error.message, 'error');
  }
}

async function loadRewards(userId) {
  if (!rewardsList) {
    return;
  }
  rewardsList.innerHTML = '<div class="small-note">در حال بارگذاری جوایز...</div>';
  try {
    const rewards = await request(`${apiBase}/users/${userId}/rewards`);
    if (!rewards || !rewards.rewards || rewards.rewards.length === 0) {
      rewardsList.innerHTML = '<div class="small-note">هیچ جایزه‌ای برای نمایش وجود ندارد.</div>';
      return;
    }
    rewardsList.innerHTML = '';
    rewards.rewards.forEach((reward) => {
      const card = document.createElement('article');
      card.className = 'gift-card';

      const icon = document.createElement('div');
      icon.className = 'gift-icon';
      icon.textContent = reward.title.charAt(0).toUpperCase();
      card.appendChild(icon);

      const title = document.createElement('h3');
      title.textContent = reward.title;
      card.appendChild(title);

      const description = document.createElement('p');
      description.textContent = reward.description;
      card.appendChild(description);

      const cost = document.createElement('span');
      cost.textContent = `${reward.cost} SMR`;
      card.appendChild(cost);

      const button = document.createElement('button');
      button.type = 'button';
      button.textContent = reward.redeemed ? 'بازخرید شده' : 'بازخرید';
      button.disabled = reward.redeemed || currentBalance < reward.cost;
      button.className = reward.redeemed ? 'secondary' : 'primary';
      button.addEventListener('click', async () => {
        try {
          await request(`${apiBase}/users/${userId}/rewards/redeem`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ reward_id: reward.id }),
          });
          showMessage('پاداش با موفقیت بازخرید شد.', 'success');
          await loadProfile(userId);
          await loadRewards(userId);
        } catch (error) {
          showMessage(error.message, 'error');
        }
      });
      card.appendChild(button);

      if (!reward.redeemed && currentBalance < reward.cost) {
        const note = document.createElement('div');
        note.className = 'small-note';
        note.textContent = 'اعتبار کافی ندارید.';
        card.appendChild(note);
      }

      rewardsList.appendChild(card);
    });
  } catch (error) {
    rewardsList.innerHTML = '<div class="small-note">خطا در بارگذاری جوایز.</div>';
    showMessage(error.message, 'error');
  }
}

async function loadStats(userId) {
  statsToday.textContent = 'در حال بارگذاری...';
  statsWeek.textContent = 'در حال بارگذاری...';
  statsMonth.textContent = 'در حال بارگذاری...';
  statsHighest.textContent = '-';
  try {
    const stats = await request(`${apiBase}/users/${userId}/stats`);
    statsToday.textContent = `${stats.today_total} SMR`;
    statsWeek.textContent = `${stats.weekly_total} SMR`;
    statsMonth.textContent = `${stats.monthly_total} SMR`;
    statsHighest.textContent = stats.highest_transaction
      ? `${stats.highest_transaction.amount} SMR — ${stats.highest_transaction.reason}`
      : 'هیچ تراکنشی ثبت نشده';
  } catch (error) {
    statsToday.textContent = '-';
    statsWeek.textContent = '-';
    statsMonth.textContent = '-';
    statsHighest.textContent = 'خطا در دریافت آمار';
  }
}

async function loadHistory(userId) {
  historyList.textContent = 'در حال بارگذاری تاریخچه...';
  try {
    const history = await request(`${apiBase}/users/${userId}/history`);
    if (!history || history.length === 0) {
      historyList.textContent = 'تاریخی برای نمایش وجود ندارد.';
      return;
    }
    historyList.innerHTML = '';
    history.slice(-10).reverse().forEach((entry) => {
      const row = document.createElement('div');
      row.className = 'history-item';
      row.textContent = `[${entry.timestamp}] ${entry.reason} (${entry.type}) → ${entry.amount} SMR`;
      historyList.appendChild(row);
    });
  } catch (error) {
    historyList.textContent = 'خطا در دریافت تاریخچه.';
  }
}

loadProfileButton.addEventListener('click', () => {
  const userId = Number(userIdInput.value.trim());
  if (!userId || Number.isNaN(userId)) {
    showMessage('لطفاً یک شناسه کاربر معتبر وارد کنید.', 'error');
    return;
  }
  loadProfile(userId);
});

registerButton.addEventListener('click', () => {
  const userId = Number(userIdInput.value.trim());
  if (!userId || Number.isNaN(userId)) {
    showMessage('لطفاً یک شناسه کاربر معتبر وارد کنید.', 'error');
    return;
  }
  registerUser(userId);
});

copyCodeButton.addEventListener('click', () => {
  const code = document.getElementById('profile-code').textContent;
  if (!code || code === '-') {
    showMessage('ابتداً پروفایل بارگذاری شود.', 'error');
    return;
  }
  navigator.clipboard.writeText(code).then(() => {
    showMessage('کد دعوت کپی شد.');
  }, () => {
    showMessage('کپی انجام نشد، لطفاً دستی کد را انتخاب کنید.', 'error');
  });
});

if (copyInviteCodeButton) {
  copyInviteCodeButton.addEventListener('click', () => {
    const code = inviteCodeText.textContent;
    if (!code || code === '-') {
      showMessage('ابتداً پروفایل بارگذاری شود.', 'error');
      return;
    }
    navigator.clipboard.writeText(code).then(() => {
      showMessage('کد دعوت کپی شد.');
    }, () => {
      showMessage('کپی انجام نشد، لطفاً دستی کد را انتخاب کنید.', 'error');
    });
  });
}

refreshButton.addEventListener('click', () => {
  if (!currentUserId) {
    showMessage('ابتدا یک کاربر انتخاب کنید.', 'error');
    return;
  }
  loadProfile(currentUserId);
});

window.addEventListener('load', async () => {
  const savedId = Number(localStorage.getItem('smr_user_id'));
  if (savedId && !Number.isNaN(savedId)) {
    userIdInput.value = savedId;
    await loadProfile(savedId);
    showPage('dashboard');
  }
  updateOnlineStatus();
  window.addEventListener('online', updateOnlineStatus);
  window.addEventListener('offline', updateOnlineStatus);
  if (downloadUrl) {
    downloadUrl.textContent = window.location.origin;
  }
  if ('serviceWorker' in navigator) {
    navigator.serviceWorker
      .register('/service-worker.js')
      .then((registration) => {
        if (registration.installing) {
          console.log('Service worker installing');
        } else if (registration.waiting) {
          console.log('Service worker installed');
        } else if (registration.active) {
          console.log('Service worker active');
        }
      })
      .catch(() => {
        showMessage('ثبت سرویس‌ورکر با مشکل مواجه شد، اپ آفلاین ممکن است به صورت کامل کار نکند.', 'error');
      });
  }
});
