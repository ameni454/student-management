# Image de l'application student-management (Spring Boot, Java 17)
# Variante « en couches » : les dépendances (57 Mo, qui changent rarement) sont
# réparties en plusieurs couches stables, poussées une seule fois sur Docker Hub ;
# chaque build ne pousse ensuite que la couche « application » (~160 Ko).
# Raison : débit montant mesuré de 26 à 30 Ko/s (un jar de 59 Mo = 30+ min de push).

# --- Étape 1 : extraction du jar Spring Boot en couches ---
FROM eclipse-temurin:17-jre-alpine AS extraction
WORKDIR /build
# Le jar est produit par "mvn package" dans le dossier target/
COPY target/student-management-0.0.1-SNAPSHOT.jar app.jar
RUN java -Djarmode=tools -jar app.jar extract --layers --launcher --destination x \
 && L=BOOT-INF/lib && for g in hibernate bytebuddy web spring autres; do mkdir -p $g/$L; done \
 && cd x/dependencies/$L \
 && mv hibernate-core-*.jar /build/hibernate/$L/ \
 && mv byte-buddy-*.jar /build/bytebuddy/$L/ \
 && mv tomcat-*.jar swagger-*.jar mysql-*.jar aspectj*.jar /build/web/$L/ \
 && mv spring-*.jar /build/spring/$L/ \
 && mv *.jar /build/autres/$L/ \
 && cd /build && find hibernate bytebuddy web spring autres x -exec touch -h -t 198001010000.00 {} +

# --- Étape 2 : image finale (JRE 17 seulement) ---
FROM eclipse-temurin:17-jre-alpine
LABEL maintainer="equipe-devops@esprit.tn"
WORKDIR /app
COPY --from=extraction /build/hibernate/ ./
COPY --from=extraction /build/bytebuddy/ ./
COPY --from=extraction /build/web/ ./
COPY --from=extraction /build/spring/ ./
COPY --from=extraction /build/autres/ ./
COPY --from=extraction /build/x/spring-boot-loader/ ./
COPY --from=extraction /build/x/snapshot-dependencies/ ./
COPY --from=extraction /build/x/application/ ./
# Port défini dans application.properties (server.port=8089)
EXPOSE 8089
ENTRYPOINT ["java", "org.springframework.boot.loader.launch.JarLauncher"]
