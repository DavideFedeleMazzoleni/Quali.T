import mongoose from "mongoose";

const shopSchema = new mongoose.Schema({
  name: {
    type: String,
    required: true,
    trim: true,
    maxlength: 255,
  },
  email: {
    type: String,
    required: true,
    unique: true,
    lowercase: true,
    trim: true,
    maxlength: 255,
  },
  password: {
    type: String,
    required: true,
    maxlength: 255,
  },
  phone: {
    type: String,
    trim: true,
    maxlength: 20,
  },
  type: {
    type: String,
    required: true,
    enum: ["temporaneo", "permanente"],
  },
  address: {
    street: {
      type: String,
      required: true,
      trim: true,
      maxlength: 255,
    },
    postalCode: {
      type: String,
      required: true,
      match: /^\d{5}$/,
    },
  },
});

shopSchema.index({ "address.street": 1 }, { unique: true });

export default mongoose.model("Shop", shopSchema);
