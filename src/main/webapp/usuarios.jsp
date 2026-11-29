<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="com.mycompany.pawcarepaii.ConexionDB"%>
<%@page import="com.mycompany.pawcarepaii.Acceso"%>
<%@page import="com.mycompany.pawcarepaii.Util"%>
<%!
    private String sel(String actual, String opcion) {
        return opcion.equals(actual) ? " selected" : "";
    }
%>
<%
    if (!Acceso.exigirRol(request, response, Acceso.ADMIN)) {
        return;
    }

    String paginaActiva = "usuarios";
    String tituloPagina = "USUARIOS";
    String subtituloPagina = "Cuentas, roles y acceso al sistema";

    int propio = Util.aEntero(
            String.valueOf(session.getAttribute("idUsuario")), 0);

    String enlace = (String) request.getAttribute("enlace");

    List<String[]> usuarios = new ArrayList<>();
    boolean cargaFallida = false;

    try (Connection cn = ConexionDB.getConexion();
         PreparedStatement ps = cn.prepareStatement(
                 "SELECT IdUsuario, NombreCompleto, Correo, Rol, Estado, "
                 + "FechaRegistro FROM Usuarios ORDER BY NombreCompleto");
         ResultSet rs = ps.executeQuery()) {

        while (rs.next()) {
            usuarios.add(new String[] {
                String.valueOf(rs.getInt("IdUsuario")),
                rs.getString("NombreCompleto"),
                rs.getString("Correo"),
                rs.getString("Rol"),
                rs.getBoolean("Estado") ? "1" : "0",
                Util.fechaHora(rs.getTimestamp("FechaRegistro"))
            });
        }

    } catch (SQLException e) {
        cargaFallida = true;
        application.log("Error al cargar usuarios", e);
    }
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>PawCare | Usuarios</title>

    <link rel="stylesheet"
          href="${pageContext.request.contextPath}/css/estilos.css">

    <link rel="stylesheet"
          href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.2/css/all.min.css">
</head>

<body>

<div class="contenedor">

    <%@ include file="/WEB-INF/jspf/menu.jspf" %>

    <main class="principal">

        <%@ include file="/WEB-INF/jspf/banner.jspf" %>
        <%@ include file="/WEB-INF/jspf/mensajes.jspf" %>

        <% if (cargaFallida) { %>
            <div class="mensaje-error">
                <i class="fa-solid fa-triangle-exclamation"></i>
                No se pudieron cargar los usuarios.
            </div>
        <% } %>

        <% if (enlace != null) { %>
            <div class="mensaje-ok" style="display:block">
                <i class="fa-solid fa-link"></i>
                Enlace de recuperación (vale 30 minutos y se usa una sola vez).
                Entrégalo a la persona interesada:
                <div class="enlace-generado"><%= Util.esc(enlace) %></div>
            </div>
        <% } %>

        <section class="tabla-contenedor">

            <div class="tabla-encabezado">
                <div>
                    <h2>Usuarios del sistema</h2>
                    <p>No puedes cambiar tu propio rol ni desactivar tu cuenta</p>
                </div>

                <div class="buscador">
                    <i class="fa-solid fa-magnifying-glass"></i>
                    <input type="text" id="buscarUsuario"
                           placeholder="Buscar usuario..."
                           onkeyup="filtrarTabla('buscarUsuario', 'tablaUsuarios')">
                </div>
            </div>

            <div class="tabla-responsive">
                <table class="tabla-datos" id="tablaUsuarios">
                    <thead>
                        <tr>
                            <th>Nombre</th>
                            <th>Correo</th>
                            <th>Rol</th>
                            <th>Estado</th>
                            <th>Registro</th>
                            <th>Acciones</th>
                        </tr>
                    </thead>
                    <tbody>
                    <% for (String[] u : usuarios) {
                           boolean activo = u[4].equals("1");
                           boolean esPropio = Integer.parseInt(u[0]) == propio; %>
                        <tr>
                            <td><strong><%= Util.esc(u[1]) %></strong></td>
                            <td><%= Util.esc(u[2]) %></td>
                            <td>
                                <form action="${pageContext.request.contextPath}/UsuarioServlet"
                                      method="POST" class="acciones">
                                    <input type="hidden" name="accion" value="rol">
                                    <input type="hidden" name="idUsuario" value="<%= u[0] %>">
                                    <select name="rol"<%= esPropio ? " disabled" : "" %>>
                                        <option<%= sel(u[3], "Administrador") %>>Administrador</option>
                                        <option<%= sel(u[3], "Veterinario") %>>Veterinario</option>
                                        <option<%= sel(u[3], "Recepcionista") %>>Recepcionista</option>
                                    </select>
                                    <% if (!esPropio) { %>
                                    <button type="submit" class="btn-accion ver"
                                            title="Guardar rol">
                                        <i class="fa-solid fa-floppy-disk"></i>
                                    </button>
                                    <% } %>
                                </form>
                            </td>
                            <td>
                                <span class="estado <%= activo ? "activo" : "inactivo" %>">
                                    <%= activo ? "Activo" : "Inactivo" %>
                                </span>
                            </td>
                            <td><%= Util.esc(u[5]) %></td>
                            <td>
                                <div class="acciones">
                                    <% if (!esPropio) { %>
                                    <form action="${pageContext.request.contextPath}/UsuarioServlet"
                                          method="POST"
                                          onsubmit="return confirmar('¿Cambiar el estado de esta cuenta?')">
                                        <input type="hidden" name="accion" value="estado">
                                        <input type="hidden" name="idUsuario" value="<%= u[0] %>">
                                        <input type="hidden" name="estado" value="<%= activo ? "0" : "1" %>">
                                        <button type="submit"
                                                class="btn-accion <%= activo ? "eliminar" : "atender" %>"
                                                title="<%= activo ? "Desactivar" : "Activar" %>">
                                            <i class="fa-solid <%= activo ? "fa-user-slash" : "fa-user-check" %>"></i>
                                        </button>
                                    </form>
                                    <% } %>
                                    <% if (activo) { %>
                                    <form action="${pageContext.request.contextPath}/UsuarioServlet"
                                          method="POST">
                                        <input type="hidden" name="accion" value="enlace">
                                        <input type="hidden" name="idUsuario" value="<%= u[0] %>">
                                        <button type="submit" class="btn-accion enlace"
                                                title="Generar enlace de recuperación">
                                            <i class="fa-solid fa-key"></i>
                                        </button>
                                    </form>
                                    <% } %>
                                </div>
                            </td>
                        </tr>
                    <% } %>
                    </tbody>
                </table>
            </div>

        </section>

    </main>

</div>

<script src="${pageContext.request.contextPath}/js/app.js"></script>

</body>
</html>
