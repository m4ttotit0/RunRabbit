# Run Rabbit!

## Descripción del Proyecto

**Run Rabbit!** combina una estética tierna en *pixel art* y fondos ilustrativos con mecánicas diseñadas para desafiar la intuición del jugador mediante trampas inesperadas, ensayo-error y persecución constante.

* **Modo Solitario:** Controlas a **DongDong**, un conejo rosado que debe recorrer cinco biomas distintos (Desierto, Bosque Boreal, Pantano, Jungla y Jardín Pálido) esquivando obstáculos y huyendo de su capitán **Rami** (una ardilla), quien ha sido poseído por la entidad **Sopro**. El objetivo es recolectar los fragmentos del cubo para purificarlo.
* **Modo Cooperativo Local (2 Jugadores):** **DongDong** y **Larry** (un gato negro) quedan atrapados dentro de Sopro y deben colaborar para recolectar las llaves y rescatar a Rami.

---

## Características Principales

* **Diseño de niveles *Rage-Bait*:** Pinchos retráctiles, sierras, cañones, plataformas que colapsan, portales y bloques ocultos.
* **Sistema de guardado:** Permite guardar y cargar el progreso de niveles desbloqueados y fragmentos recolectados.
* **Opciones de accesibilidad:** Interruptor integrado en la interfaz para activar o desactivar los *screamers* al perder.
* **Cinco biomas diferenciados** en modo individual más un escenario especial para el modo cooperativo.

---

## Requisitos e Instrucciones de Compilación

### Ejecución directa (sin compilar)
Si ya dispones del archivo ejecutable compilado (`RunRabbit.exe`), **no es necesario tener instalado Godot Engine**; basta con ejecutar el archivo directamente en Windows.

### Compilación desde el código fuente

#### 1. Requisitos previos
* Tener instalado **Godot Engine 4.x** (versión estándar, no se requiere versión .NET/C# ya que el proyecto está programado íntegramente en GDScript).
* Contar con las plantillas de exportación (*Export Templates*) instaladas en el motor (disponibles desde `Editor > Administrar plantillas de exportación`).

#### 2. Descarga e importación del proyecto
1. Clonar el repositorio oficial mediante consola utilizando el comando:
   ```bash
   git clone https://github.com/m4ttotit0/RunRabbit.git
2. Abrir el gestor de proyectos de Godot Engine, hacer clic en el botón Importar, seleccionar el archivo project.godot ubicado en la raíz de la carpeta descargada y presionar Importar y editar.
#### 3. Generación del ejecutable (Compilación)
1. Dentro del editor de Godot, dirigirse al menú superior y seleccionar Proyecto > Exportar...
2. En la ventana de exportación, hacer clic en Añadir... y elegir la plataforma de destino correspondiente (por ejemplo, Windows Desktop o Linux/X11).
3. Verificar que la escena principal configurada sea el menú inicial del juego y presionar el botón Exportar proyecto...
4. Seleccionar la carpeta de destino, asignar el nombre del archivo de salida (por ejemplo, RunRabbit.exe) y guardar. Una vez finalizado el proceso, el archivo ejecutable estará listo para iniciarse directamente sin necesidad de abrir el motor.
