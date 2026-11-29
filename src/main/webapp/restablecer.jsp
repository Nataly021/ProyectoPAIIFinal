<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="com.mycompany.pawcarepaii.ConexionDB"%>
<%@page import="com.mycompany.pawcarepaii.Util"%>
<%
    String token = Util.limpiar(request.getParameter("token"));
    boolean tokenValido = false;

    if (!token.isEmpty()) {
        String sql = "SELECT COUNT(*) FROM RecuperacionPassword "
                + "WHERE TokenHash = ? AND FechaUso IS NULL "
                + "AND FechaExpiracion > SYSDATETIME()";

        try (Connection cn = ConexionDB.getConexion();
             PreparedStatement ps = cn.prepareStatement(sql)) {

            ps.setString(1, Util.sha256(token));

            try (ResultSet rs = ps.executeQuery()) {
                tokenValido = rs.next() && rs.getInt(1) > 0;
            }

        } catch (SQLException e) {
            application.log("Error al validar el enlace de recuperacion", e);
        }
    }
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport"
          content="width=device-width, initial-scale=1.0">

    <title>PawCare | Nueva contraseña</title>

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
            <h2>Crea una contraseña nueva.</h2>
            <p>
                Elige una contraseña segura que
                no uses en otros sitios.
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
                <i class="fa-solid fa-lock"></i>
            </div>

            <% if (!tokenValido) { %>

                <h2>Enlace no válido</h2>

                <div class="alerta error">
                    El enlace ya venció o fue utilizado.
                    Solicita uno nuevo.
                </div>

                <div class="registro">
                    <a href="recuperar.jsp">
                        Solicitar otro enlace
                    </a>
                </div>

            <% } else { %>

                <h2>Nueva contraseña</h2>

                <% if (request.getAttribute("error") != null) { %>
                    <div class="alerta error">
                        <%= Util.esc((String) request.getAttribute("error")) %>
                    </div>
                <% } %>

                <p class="subtitulo">
                    Mínimo 12 caracteres.
                </p>

                <form action="${pageContext.request.contextPath}/RestablecerServlet"
                      method="POST">

                    <input type="hidden" name="token"
                           value="<%= Util.esc(token) %>">

                    <div class="campo">
                        <label>Contraseña nueva</label>

                        <div class="input-box">
                            <i class="fa-solid fa-lock"></i>
                            <input type="password"
                                   name="password"
                                   minlength="12"
                                   autocomplete="new-password"
                                   required>
                        </div>
                    </div>

                    <div class="campo">
                        <label>Confirmar contraseña</label>

                        <div class="input-box">
                            <i class="fa-solid fa-lock"></i>
                            <input type="password"
                                   name="confirmarPassword"
                                   minlength="12"
                                   autocomplete="new-password"
                                   required>
                        </div>
                    </div>

                    <button type="submit" class="btn-login">
                        Guardar contraseña
                        <i class="fa-solid fa-arrow-right"></i>
                    </button>

                </form>

            <% } %>

        </div>
    </div>

</div>

</body>
</html>
