import { createClient }
  from 'https://esm.sh/@supabase/supabase-js@2'

import { initializeApp }
  from 'https://www.gstatic.com/firebasejs/13.2.0/firebase-app.js'

  import {
getAuth,
GoogleAuthProvider,
GithubAuthProvider,
OAuthProvider,
signInWithPopup,
linkWithPopup,
onAuthStateChanged,
signOut
} from 'https://www.gstatic.com/firebasejs/13.2.0/firebase-auth.js'

import {
  getDatabase,
  ref,
  onValue
} from 'https://www.gstatic.com/firebasejs/13.2.0/firebase-database.js'


// SUPABASE

const supabase = createClient(
  'https://ailndpxbmmwgebuvlsix.supabase.co',
  'sb_publishable_rxbWjEOQASgfB5JmUVF07A_tor84chh'
)


// FIREBASE

const firebaseConfig = {
  apiKey: "AIzaSyA51gEHT6IJV7bOSvF0oV6MIVNmBEBSCmE",
  authDomain: "meow-c6c2c.firebaseapp.com",
  databaseURL: "https://meow-c6c2c-default-rtdb.firebaseio.com",
  projectId: "meow-c6c2c",
  storageBucket: "meow-c6c2c.firebasestorage.app",
  messagingSenderId: "394343535106",
  appId: "1:394343535106:web:c80357656aecc13feccd1b",
  measurementId: "G-EDBSL7EQ67"
}

const app = initializeApp(firebaseConfig)
const auth = getAuth(app)
document.getElementById('fbLinkGithub')
.addEventListener('click', async () => {
try {
  const user = auth.currentUser

  if (!user) {
    alert('Сначала войди через Google')
    return
  }

  await linkWithPopup(user, new GithubAuthProvider())

  alert('GitHub успешно привязан!')
} catch (error) {
  console.error(error)
  alert(error.message)
}
})
const db = getDatabase(app)



function status(id, message) {
  document.getElementById(id).textContent = message
}

function showUsers(id, names) {
  const list = document.getElementById(id)
  list.replaceChildren()

  if (names.length === 0) {
    const li = document.createElement('li')
    li.textContent = 'Пользователей пока нет'
    list.appendChild(li)
    return
  }

  names.forEach(name => {
    const li = document.createElement('li')
    li.textContent = name
    list.appendChild(li)
  })
}
// АВТОРИЗАЦИЯ ЧЕРЕЗ ВК

const VKID = window.VKIDSDK

let vkToken = null
const vkWidget = new VKID.OneTap()

VKID.Config.init({
app: 54891399,
redirectUrl: 'https://isssony.github.io/flutter-mobile-lab/auth.html',
responseMode: VKID.ConfigResponseMode.Callback,
source: VKID.ConfigSource.LOWCODE,
scope: ''
})

// Показываем профиль
async function showVKProfile(data) {
const info = await VKID.Auth.userInfo(data.access_token)
const user = info.user

const name = [
user.first_name,
user.last_name
].filter(Boolean).join(' ') || 'Пользователь ВК'

document.getElementById('vkLogin').hidden = true
document.getElementById('vkProfile').hidden = false
document.getElementById('vkName').textContent = name

// Загружаем тестовые логины из Supabase
const { data: users, error } = await supabase
.from('users')
.select('id')

if (error) {
document.getElementById('vkStatus').textContent =
  'Ошибка загрузки списка: ' + error.message
return
}

const list = document.getElementById('vkUsers')
list.replaceChildren()

users.forEach(user => {
const li = document.createElement('li')
li.textContent = user.id
list.appendChild(li)
})

document.getElementById('vkStatus').textContent =
'Авторизация через VK ID успешна'
}

// Виджет входа
vkWidget.render({
container: document.getElementById('vkOneTap'),
showAlternativeLogin: true
})
.on(VKID.WidgetEvents.ERROR, error => {
console.error('Ошибка VK ID:', error)
document.getElementById('vkStatus').textContent =
'Ошибка авторизации ВК'
})
.on(VKID.OneTapInternalEvents.LOGIN_SUCCESS, async payload => {
try {
const data = await VKID.Auth.exchangeCode(
  payload.code,
  payload.device_id
)

vkToken = data.access_token

await showVKProfile(data)
} catch (error) {
console.error('Ошибка входа ВК:', error)
document.getElementById('vkStatus').textContent =
  'Не удалось завершить вход через ВК'
}
})

// Выход
document.getElementById('vkLogout')
.addEventListener('click', async () => {
try {
  if (vkToken) {
    await VKID.Auth.logout(vkToken)
  }

  vkToken = null

  document.getElementById('vkProfile').hidden = true
  document.getElementById('vkLogin').hidden = false

  vkWidget.show()

  document.getElementById('vkStatus').textContent =
    'Вы вышли из ВК'
} catch (error) {
  console.error('Ошибка выхода ВК:', error)
  document.getElementById('vkStatus').textContent =
    'Ошибка выхода'
}
})

// 1. АВТОРИЗАЦИЯ SUPABASE
document.querySelectorAll('[data-sb]').forEach(button => {
button.addEventListener('click', async () => {
const provider = button.dataset.sb

const redirectTo = window.location.origin +
  window.location.pathname

console.log('Провайдер:', provider)
console.log('Адрес возврата:', redirectTo)

const { error } = await supabase.auth.signInWithOAuth({
  provider,
  options: {
    redirectTo: redirectTo
  }
})

if (error) {
  console.error('Ошибка авторизации:', error)
  status('sbStatus', error.message)
}
})
})


// ПОЛУЧЕНИЕ СПИСКА ИЗ SUPABASE

async function loadSupabaseUsers() {
  const { data, error } = await supabase
    .from('users')
    .select('id')

  if (error) {
    status('sbStatus', error.message)
    return
  }

  showUsers('sbUsers', data.map(user => user.id))
}


// ОТСЛЕЖИВАНИЕ АВТОРИЗАЦИИ SUPABASE

let sbChannel = null

function showSupabaseProfile(user) {
  document.getElementById('sbLogin').hidden = !!user
  document.getElementById('sbProfile').hidden = !user

  if (sbChannel) {
    supabase.removeChannel(sbChannel)
    sbChannel = null
  }

  if (!user) {
    showUsers('sbUsers', [])
    return
  }
  console.log('Провайдеры:', user.app_metadata.providers)
  console.log('Основной провайдер:', user.app_metadata.provider)
  
  const name =
    user.user_metadata.full_name ||
    user.user_metadata.name ||
    user.user_metadata.user_name ||
    user.email ||
    'Пользователь'

  document.getElementById('sbName').textContent = name

  loadSupabaseUsers()

  sbChannel = supabase
    .channel('auth-users')
    .on(
      'postgres_changes',
      {
        event: '*',
        schema: 'public',
        table: 'users'
      },
      () => loadSupabaseUsers()
    )
    .subscribe()
}

supabase.auth.onAuthStateChange((event, session) => {
  // Запросы к Supabase выполняем после завершения
  // обработки изменения авторизации
  setTimeout(() => {
    showSupabaseProfile(session?.user ?? null)
  }, 0)
})


// ВЫХОД ИЗ SUPABASE

document.getElementById('sbLogout')
  .addEventListener('click', async () => {
    const { error } = await supabase.auth.signOut()

    if (error) {
      status('sbStatus', error.message)
    }
  })


// 2. АВТОРИЗАЦИЯ FIREBASE

document.querySelectorAll('[data-fb]').forEach(button => {
  button.addEventListener('click', async () => {
    const type = button.dataset.fb
    let provider

    if (type === 'google') {
      provider = new GoogleAuthProvider()
    }

    if (type === 'github') {
      provider = new GithubAuthProvider()
    }

    if (type === 'apple') {
      provider = new OAuthProvider('apple.com')
      provider.addScope('email')
      provider.addScope('name')
    }

    if (!provider) return

    try {
      await signInWithPopup(auth, provider)
      status('fbStatus', 'Авторизация успешна')
    } catch (error) {
      status('fbStatus', error.message)
      console.error(error)
    }
  })
})


// ОТСЛЕЖИВАНИЕ АВТОРИЗАЦИИ FIREBASE

let stopFirebaseListener = null

onAuthStateChanged(auth, user => {
  if (stopFirebaseListener) {
    stopFirebaseListener()
    stopFirebaseListener = null
  }

  document.getElementById('fbLogin').hidden = !!user
  document.getElementById('fbProfile').hidden = !user

  if (!user) {
    showUsers('fbUsers', [])
    return
  }

  document.getElementById('fbName').textContent =
    user.displayName || user.email || 'Пользователь'

  // FIREBASE REALTIME DATABASE
  stopFirebaseListener = onValue(
    ref(db, 'users'),

    snapshot => {
      const users = snapshot.val() || {}

      const names = Object.values(users)
        .map(item => item?.login)
        .filter(name => typeof name === 'string')

      showUsers('fbUsers', names)
    },

    error => {
      status('fbStatus', error.message)
    }
  )
})


// ВЫХОД ИЗ FIREBASE

document.getElementById('fbLogout')
  .addEventListener('click', async () => {
    try {
      await signOut(auth)
      status('fbStatus', 'Вы вышли из аккаунта')
    } catch (error) {
      status('fbStatus', error.message)
    }
  })
