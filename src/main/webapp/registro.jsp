<%-- 
    Document   : registro
    Created on : 19 nov 2026, 9:20:34 p. m.
    Author     : susyo
--%>


<%@page contentType="text/html" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">

    <title>PawCare | Crear cuenta</title>

    <link rel="stylesheet"
          href="${pageContext.request.contextPath}/css/login.css">

    <link rel="stylesheet"
          href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.2/css/all.min.css">
</head>

<body>
<div class="login-container">

    <div class="login-info">
        <div class="marca">
            <i class="fa-solid fa-paw"></i>
            <h1>PAWCARE</h1>
            <p>Cuidamos a quienes te hacen feliz</p>
        </div>

        <div class="mensaje">
            <h2>¡Únete a nuestra familia PawCare!</h2>
            <p>
                Crea tu cuenta y comienza a gestionar
                el bienestar de nuestras mascotas
                de manera profesional.
            </p>
        </div>

        <div class="decoracion">
            <i class="fa-solid fa-dog"></i>
            <i class="fa-solid fa-cat"></i>
            <i class="fa-solid fa-heart"></i>
        </div>
    </div>

    <div class="login-formulario">
        <div class="form-box">

            <div class="icono-login">
                <i class="fa-solid fa-user-plus"></i>
            </div>

            <h2>Crear cuenta</h2>
            <p class="subtitulo">
                Completa tus datos para registrarte
            </p>

            <form action="${pageContext.request.contextPath}/RegistroServlet"
                  method="POST">

                <div class="campo">
                    <label>Nombre completo</label>
                    <div class="input-box">
                        <i class="fa-solid fa-user"></i>
                        <input type="text"
                               name="nombre"
                               placeholder="Tu nombre completo"
                               maxlength="100"
                               autocomplete="name"
                               required>
                    </div>
                </div>

                <div class="campo">
                    <label>Correo electrónico</label>
                    <div class="input-box">
                        <i class="fa-solid fa-envelope"></i>
                        <input type="email"
                               name="correo"
                               placeholder="ejemplo@correo.com"
                               maxlength="150"
                               autocomplete="email"
                               required>
                    </div>
                </div>

                <div class="campo">
                    <label>Contraseña</label>
                    <div class="input-box">
                        <i class="fa-solid fa-lock"></i>
                        <input type="password"
                               name="password"
                               id="password"
                               minlength="12"
                               maxlength="72"
                               autocomplete="new-password"
                               placeholder="Mínimo 12 caracteres"
                               required>
                    </div>
                </div>

                <div class="campo">
                    <label>Confirmar contraseña</label>
                    <div class="input-box">
                        <i class="fa-solid fa-shield-halved"></i>
                        <input type="password"
                               name="confirmarPassword"
                               id="confirmarPassword"
                               minlength="12"
                               maxlength="72"
                               autocomplete="new-password"
                               placeholder="Repite tu contraseña"
                               required>
                    </div>
                </div>

                <button type="submit" class="btn-login">
                    Crear mi cuenta
                    <i class="fa-solid fa-arrow-right"></i>
                </button>
            </form>

            <div class="registro">
                ¿Ya tienes una cuenta?
                <a href="login.jsp">Inicia sesión</a>
            </div>

            <div class="footer">
                <i class="fa-solid fa-shield-halved"></i>
                Tus datos estarán protegidos
            </div>

        </div>
    </div>
</div>

<script>
document.querySelector("form").addEventListener("submit", function(e) {
    const password = document.getElementById("password").value;
    const confirmar = document.getElementById("confirmarPassword").value;

    if (password !== confirmar) {
        e.preventDefault();
        alert("Las contraseñas no coinciden.");
    }
});
</script>

</body>
</html>
