FROM eclipse-temurin:17-jdk-jammy AS build
WORKDIR /build
COPY .mvn/ .mvn/
COPY mvnw pom.xml ./
RUN sh mvnw -B -ntp dependency:go-offline
COPY src/main/ src/main/
# A clean, single-module build produces one executable .jar and a .jar.original.
# Copying to a file also makes the build fail if a second .jar is introduced.
RUN sh mvnw -B -ntp -Dmaven.test.skip=true package && cp target/*.jar /rippo.jar

FROM eclipse-temurin:17-jre-jammy
WORKDIR /app
COPY --from=build /rippo.jar app.jar
USER 10001:10001
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
