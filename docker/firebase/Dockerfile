FROM node:22-alpine

RUN npm install -g firebase-tools@13

WORKDIR /emulator
COPY firebase.json /emulator/firebase.json

EXPOSE 9099

CMD ["firebase", "emulators:start", "--only", "auth", "--project", "demo-odontobit"]
