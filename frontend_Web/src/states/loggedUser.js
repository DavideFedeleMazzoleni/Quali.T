import { reactive } from 'vue'

const initialUserState = {
  token: undefined,
  email: undefined,
  id: undefined,
  self: undefined,
  role: undefined,
}

const loggedUser = reactive({ ...initialUserState })

function setLoggedUser(data) {
  loggedUser.token = data.token
  loggedUser.email = data.email
  loggedUser.id = data.id
  loggedUser.self = data.self
  loggedUser.role = data.role || 'user'
}

function clearLoggedUser() {
  Object.assign(loggedUser, initialUserState)
}

export { loggedUser, setLoggedUser, clearLoggedUser }
