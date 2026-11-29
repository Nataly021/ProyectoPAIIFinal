<%-- 
    Document   : recuperar
    Created on : 19 nov 2026, 9:38:22 p. m.
    Author     : susyo
--%>


<%@page contentType="text/html" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport"
          content="width=device-width, initial-scale=1.0">

    <title>PawCare | Recuperar contraseña</title>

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
            <h2>¡Recupera el acceso a tu cuenta!</h2>
            <p>
                Estamos aquí para ayudarte a
                regresar a PawCare de forma segura.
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
                <i class="fa-solid fa-key"></i>
            </div>

            <h2>¿Olvidaste tu contraseña?</h2>

            <p class="subtitulo">
                Ingresa tu correo electrónico.
                Generaremos un enlace para restablecer
                tu contraseña, que te entregará el
                administrador del sistema.
            </p>

            <% if (request.getAttribute("exito") != null) { %>
                <div class="alerta exito">
                    <%= request.getAttribute("exito") %>
                </div>
            <% } %>

            <% if (request.getAttribute("error") != null) { %>
                <div class="alerta error">
                    <%= request.getAttribute("error") %>
                </div>
            <% } %>

            <form action="${pageContext.request.contextPath}/RecuperarServlet"
                  method="POST">

                <div class="campo">
                    <label>Correo electrónico</label>

                    <div class="input-box">
                        <i class="fa-solid fa-envelope"></i>

                        <input type="email"
                               name="correo"
                               placeholder="ejemplo@correo.com"
                               autocomplete="email"
                               required>
                    </div>
                </div>

                <button type="submit" class="btn-login">
                    Solicitar recuperación
                    <i class="fa-solid fa-arrow-right"></i>
                </button>

            </form>

            <div class="registro">
                <a href="login.jsp">
                    <i class="fa-solid fa-arrow-left"></i>
                    Volver a iniciar sesión
                </a>
            </div>

        </div>
    </div>

</div>

</body>
</html>
