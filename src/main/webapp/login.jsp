<%-- 
    Document   : login
    Created on : 19 nov 2026, 9:15:03 p. m.
    Author     : susyo
--%>

<%@page contentType="text/html" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>PawCare | Iniciar sesión</title>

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
            <h2>El bienestar de cada mascota
                es nuestra prioridad.</h2>

            <p>
                Una plataforma moderna para gestionar
                mascotas, citas, veterinarios y
                servicios clínicos.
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
                <i class="fa-solid fa-paw"></i>
            </div>

            <h2>¡Bienvenido de nuevo!</h2>
            
<%
    String aviso = null;

    if ("exitoso".equals(request.getParameter("registro"))) {
        aviso = "Tu cuenta fue creada. Ya puedes iniciar sesión.";
    } else if ("1".equals(request.getParameter("salida"))) {
        aviso = "Cerraste sesión correctamente.";
    } else if ("restablecida".equals(request.getParameter("clave"))) {
        aviso = "Tu contraseña fue actualizada. Inicia sesión con la nueva.";
    }
%>

<% if (aviso != null) { %>
    <div class="alerta exito"><%= aviso %></div>
<% } %>

<% if (request.getAttribute("error") != null) { %>
    <div class="alerta error">
        <%= "Correo o contraseña incorrectos.".equals(
                request.getAttribute("error"))
                ? "Correo o contraseña incorrectos."
                : "Error interno al iniciar sesión." %>
    </div>
<% } %>

            <p class="subtitulo">
                Ingresa tus datos para continuar
            </p>

            <form action="${pageContext.request.contextPath}/LoginServlet"
                  method="POST">

                <div class="campo">
                    <label>Correo electrónico</label>

                    <div class="input-box">
                        <i class="fa-solid fa-envelope"></i>
                        <input type="email"
                               name="correo"
                               placeholder="ejemplo@correo.com"
                               autocomplete="username"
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
                               placeholder="Ingresa tu contraseña"
                               autocomplete="current-password"
                               required>

                        <i class="fa-solid fa-eye"
                           id="verPassword"
                           onclick="mostrarPassword()"></i>
                    </div>
                </div>

                <div class="opciones">
                    <a href="recuperar.jsp">
                        ¿Olvidaste tu contraseña?
                    </a>
                </div>

                <button type="submit" class="btn-login">
                    Iniciar sesión
                    <i class="fa-solid fa-arrow-right"></i>
                </button>

            </form>

            <div class="registro">
                ¿No tienes una cuenta?
                <a href="registro.jsp">Regístrate aquí</a>
            </div>

            <div class="footer">
                <i class="fa-solid fa-shield-halved"></i>
                Acceso seguro a PawCare
            </div>

        </div>
    </div>

</div>

<script>
function mostrarPassword() {
    const input = document.getElementById("password");
    const icono = document.getElementById("verPassword");

    if (input.type === "password") {
        input.type = "text";
        icono.classList.replace("fa-eye", "fa-eye-slash");
    } else {
        input.type = "password";
        icono.classList.replace("fa-eye-slash", "fa-eye");
    }
}
</script>

</body>
</html>

