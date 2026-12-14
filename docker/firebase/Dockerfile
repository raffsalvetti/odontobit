FROM node:22-alpine

RUN npm install -g firebase-tools@13

WORKDIR /emulator
COPY firebase.json /emulator/firebase.json
COPY entrypoint.sh /emulator/entrypoint.sh
RUN chmod +x /emulator/entrypoint.sh && mkdir -p /emulator/data

EXPOSE 9099

CMD ["/emulator/entrypoint.sh"]
