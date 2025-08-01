class SigninForm {
  String contact;

  SigninForm({required this.contact});

  Map<String, dynamic> toJson() {
    return {
      'contact': contact,
    };
  }
}
