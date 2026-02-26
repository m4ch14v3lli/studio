// Placeholder telemedicine (WebRTC/Twilio) integration service.
// In production integrate with Twilio Programmable Video or a WebRTC SFU.

async function createTelemedicineSession ({ appointmentId, doctorId, patientId }) {
  // TODO: call external provider to create a video room.
  return {
    provider: 'twilio-placeholder',
    roomId: `ROOM-${appointmentId}-${Date.now()}`,
    doctorId,
    patientId,
    joinUrlDoctor: `https://video.example.com/join/doctor/ROOM-${appointmentId}`,
    joinUrlPatient: `https://video.example.com/join/patient/ROOM-${appointmentId}`
  };
}

module.exports = {
  createTelemedicineSession
};

