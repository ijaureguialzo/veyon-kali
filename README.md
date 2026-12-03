# veyon-kali

Instalación de Veyon en un aula con Kali Linux.

## Compilar los paquetes

Los tres paquetes (`.deb` arm64, `.deb` amd64 y el bundle de macOS) se
construyen en local con `make`:

```shell
make all         # arm64 + amd64 + macOS
make arm64       # solo el .deb arm64
make amd64       # solo el .deb amd64
make macos       # solo el bundle y el DMG de macOS
make patch-check # verifica que los parches aplican sobre el upstream pinneado
make help        # lista los objetivos
```

El empaquetado de macOS se basa en una serie de parches (`patches/`) que se
aplican sobre una copia editable del checkout upstream (`build/veyon-macos`).
`make patch-check` verifica los parches antes de compilar (clona o actualiza
el checkout si hace falta) y muestra qué parches aplican limpio, cuáles son
fusionados a tres vías y cuáles fallan.  Al actualizar la versión del
upstream (`VEYON_VERSION` en `.env`) conviene ejecutarlo y corregir o
regenerar los parches que fallen (los scripts `scripts/regen-*-patch.sh`
regeneran los parches generados a máquina).

La misma compilación se ejecuta en GitHub Actions
(`.github/workflows/build.yml`): cada `.deb` se compila en Docker con el
mismo Makefile, y el paquete de macOS en un runner macOS.  El workflow
solo se lanza al subir una etiqueta de versión `vX.Y.Z` (p. ej. `v4.11.6`),
y adjunta los tres paquetes a la release de GitHub de esa etiqueta:

```shell
git tag v4.11.6
git push origin v4.11.6
```

Los push a ramas y los pull requests no lo ejecutan.

Los tres paquetes incluyen las traducciones de Veyon (39 idiomas), de modo
que la aplicación arranca en el idioma del sistema y el configurador ofrece
la lista de idiomas disponibles.

## Prerrequisitos

### 1. Habilitar SSH en cada host

```shell
sudo systemctl start ssh.service
sudo systemctl enable ssh.service
```

### 2. Configurar el inventario

Copiar los archivos de ejemplo y rellenar los datos en cada uno de ellos:

```shell
cp inventory/hosts.ini.example inventory/hosts.ini
cp roles/configurar-profesor/files/ordenadores.csv.example roles/configurar-profesor/files/ordenadores.csv
cp vars/main.yml.example vars/main.yml
```

### 3. Copiar la clave SSH a todos los hosts

`make setup-ssh` recorre `inventory/hosts.ini`, extrae la dirección de
cada host y copia la clave pública (`~/.ssh/id_rsa.pub` por defecto)
para el usuario `ciber` a cada uno de ellos:

```shell
make setup-ssh
```

Para una copia totalmente automática, sin que te pida la contraseña,
pásala como variable `SSHPASS` (requiere [`sshpass`](https://github.com/stevej62/sshpass)):

```shell
SSHPASS='mi_password' make setup-ssh
```

También puedes cambiar el usuario o la clave:

```shell
make setup-ssh SSH_USER=ciber SSH_KEY=~/.ssh/id_ed25519.pub
```

## Lanzar el playbook

```shell
make apply
```

> Pedirá la contraseña del usuario para poder elevar privilegios y hacer la instalación.
